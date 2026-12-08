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
            ]
    resultados <- mapM ejecutar pruebas
    if and resultados then return () else exitFailure

ejecutar :: (String, IO Bool) -> IO Bool
ejecutar (nombre, accion) = do
    exito <- accion
    putStrLn ((if exito then "OK: " else "ERROR: ") ++ nombre)
    return exito
