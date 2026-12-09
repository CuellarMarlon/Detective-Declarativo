import Contexto
import Data.List (isInfixOf)
import Formula
import Objetivo
import PrologBridge
import System.Exit (exitFailure)

main :: IO ()
main = do
    let contextoProp = Contexto ["A", "B"] [] [] []
        contextoPred = Contexto [] ["ana", "bruno"]
            [("persona", ["ana", "bruno"])] [("culpable", 1), ("sospechoso", 1)]
        pruebas =
            [ ("consecuencia proposicional", do
                r <- analizarFormula contextoProp
                    [Implicacion (Proposicion "B") (Proposicion "A"), Negacion (Proposicion "A")]
                    (Negacion (Proposicion "B"))
                return (r == Right Deducida))
            , ("conclusion de predicados cuantificada", do
                r <- analizarFormula contextoPred
                    [ParaTodo "x" "persona" (Predicado "culpable" [Variable "x"])]
                    (Predicado "culpable" [Individuo "ana"])
                return (r == Right Deducida))
            , ("posibilidad", do
                r <- resolverObjetivo contextoProp [] (Posibilidad (Proposicion "A"))
                return (r == Right (RespuestaPosibilidad True)))
            , ("busqueda por individuos", do
                r <- resolverObjetivo contextoPred
                    [ParaTodo "x" "persona" (Predicado "culpable" [Variable "x"])]
                    (Buscar "y" "persona" (Predicado "culpable" [Variable "y"]))
                return (r == Right (RespuestaBusqueda [("ana", Deducida), ("bruno", Deducida)])))
            , ("busqueda respeta variable cuantificada interna", do
                r <- resolverObjetivo contextoPred []
                    (Buscar "x" "persona"
                        (Existe "x" "persona" (Predicado "culpable" [Variable "x"])))
                return (case r of Right (RespuestaBusqueda [("ana", Indeterminada), ("bruno", Indeterminada)]) -> True; _ -> False))
            , ("rechazar formulas con declaraciones invalidas", do
                r <- analizarFormula contextoPred [] (Predicado "desconocido" [Individuo "ana"])
                return (case r of Left _ -> True; _ -> False))
            , ("generar prueba formal con modus ponens", do
                r <- demostrarProposicional
                    [Proposicion "A", Implicacion (Proposicion "A") (Proposicion "B")]
                    (Proposicion "B")
                return (case r of Right pasos -> any (isInfixOf "RI1") pasos; _ -> False))
            , ("informar cuando no hay prueba formal", do
                r <- demostrarProposicional [Implicacion (Proposicion "A") (Proposicion "B")]
                    (Proposicion "B")
                return (case r of Left _ -> True; _ -> False))
            , ("demostrar predicado por instanciacion y modus ponens", do
                let premisas =
                        [ ParaTodo "x" "persona"
                            (Implicacion
                                (Predicado "culpable" [Variable "x"])
                                (Predicado "sospechoso" [Variable "x"]))
                        , Predicado "culpable" [Individuo "ana"]
                        ]
                r <- demostrarFormula contextoPred premisas
                    (Predicado "sospechoso" [Individuo "ana"])
                return (case r of
                    Right pasos -> any (isInfixOf "RI14") pasos
                        && any (isInfixOf "RI1") pasos
                    _ -> False))
            , ("completar prueba proposicional con resolucion", do
                let simbolos = Contexto ["NA", "NB", "NC", "S"] [] [] []
                    na = Proposicion "NA"
                    nb = Proposicion "NB"
                    nc = Proposicion "NC"
                    s = Proposicion "S"
                    premisas =
                        [ Equivalencia na
                            (Disyuncion
                                (Conjuncion s (Negacion na))
                                (Conjuncion (Negacion s) na))
                        , Equivalencia nb s
                        , Equivalencia nb (Negacion nc)
                        , Equivalencia nc na
                        ]
                    meta = Conjuncion na (Conjuncion (Negacion nb) nc)
                r <- demostrarFormula simbolos premisas meta
                return (case r of
                    Right pasos -> any (isInfixOf "Prueba completa por resolucion") pasos
                        && any (isInfixOf "clausula vacia") pasos
                    _ -> False))
            , ("completar prueba de predicados con eliminacion existencial", do
                let contextoExistencial = Contexto [] ["ana", "bruno"]
                        [("persona", ["ana", "bruno"])] [("culpable", 1), ("ayudo", 2)]
                let premisa = Existe "x" "persona"
                        (Conjuncion
                            (Predicado "culpable" [Variable "x"])
                            (Predicado "ayudo" [Variable "x", Individuo "ana"]))
                    meta = Existe "y" "persona"
                        (Predicado "culpable" [Variable "y"])
                r <- demostrarFormula contextoExistencial [premisa] meta
                return (case r of
                    Right pasos -> any (isInfixOf "Prueba completa por resolucion") pasos
                        && any (isInfixOf "FALSO") pasos
                    _ -> False))
            , ("completar el caso de Craig de siete sospechosos", do
                let symbols = ["A", "B", "C", "D", "E", "F", "G"]
                    named name = Proposicion name
                    premisas =
                        [ Implicacion
                            (Conjuncion (Negacion (named "E")) (Negacion (named "F")))
                            (Disyuncion (Negacion (named "C")) (Negacion (named "D")))
                        , Implicacion (named "B") (Conjuncion (named "A") (named "C"))
                        , Implicacion (named "F") (Conjuncion (named "G") (named "E"))
                        ]
                    meta = Implicacion
                        (Negacion (Conjuncion (named "E") (named "A")))
                        (Negacion (Conjuncion (named "B") (named "D")))
                    contexto = Contexto symbols [] [] []
                r <- demostrarFormula contexto premisas meta
                return (case r of
                    Right pasos -> any (isInfixOf "Prueba completa por resolucion") pasos
                        && any (isInfixOf "FALSO") pasos
                    _ -> False))
            , ("mostrar los dos modelos de una conclusion indeterminada", do
                r <- modelosFormula contextoPred [] (Predicado "culpable" [Individuo "ana"])
                return (case r of
                    Right lineas -> any (isInfixOf "MODELO_POSITIVO") lineas
                        && any (isInfixOf "MODELO_NEGATIVO") lineas
                    _ -> False))
            , ("localizar un nucleo de premisas contradictorias", do
                let contexto = Contexto ["A", "B"] [] [] []
                    a = Proposicion "A"
                    b = Proposicion "B"
                r <- nucleoInconsistente contexto [a, b, Negacion a]
                return (case r of
                    Right nucleo -> map fst nucleo == [1, 3]
                    _ -> False))
            , ("detener un motor que supera el tiempo asignado", do
                r <- ejecutarPrologConLimite 100000 [] "sleep(2)"
                return (case r of
                    Left mensaje -> isInfixOf "El análisis superó el límite" mensaje
                    _ -> False))
            ]
    resultados <- mapM ejecutar pruebas
    if and resultados then return () else exitFailure

ejecutar :: (String, IO Bool) -> IO Bool
ejecutar (nombre, accion) = do
    exito <- accion
    putStrLn ((if exito then "OK: " else "ERROR: ") ++ nombre)
    return exito
