import Contexto
import Formula
import ValidarFormula

comprobar :: String -> Bool -> IO Bool
comprobar nombre condicion = do
    if condicion
        then putStrLn ("OK: " ++ nombre)
        else putStrLn ("ERROR: " ++ nombre)
    return condicion

main :: IO ()
main = do
    let caso =
            Contexto
                ["A"]
                ["ana"]
                [("persona", ["ana"])]
                [("culpable", 1)]

    resultados <- sequence
        [ comprobar "proposicion declarada"
            (null (validarFormula caso (Proposicion "A")))

        , comprobar "proposicion desconocida"
            (not (null (validarFormula caso (Proposicion "B"))))

        , comprobar "predicado valido"
            (null (validarFormula caso
                (Predicado "culpable" [Individuo "ana"])))

        , comprobar "individuo desconocido"
            (not (null (validarFormula caso
                (Predicado "culpable" [Individuo "bruno"]))))

        , comprobar "cantidad incorrecta de argumentos"
            (not (null (validarFormula caso
                (Predicado "culpable" [Individuo "ana", Individuo "ana"]))))

        , comprobar "variable cuantificada"
            (null (validarFormula caso
                (ParaTodo "x" "persona"
                    (Predicado "culpable" [Variable "x"]))))

        , comprobar "categoria desconocida"
            (not (null (validarFormula caso
                (ParaTodo "x" "testigo"
                    (Predicado "culpable" [Variable "x"])))))

        , comprobar "variable permitida en busqueda"
            (null (validarFormulaConVariables caso ["x"]
                (Predicado "culpable" [Variable "x"])))

        , comprobar "variable libre en formula cerrada"
            (not (null (validarFormula caso
                (Predicado "culpable" [Variable "x"]))))
        ]

    if and resultados
        then putStrLn "\nTodas las pruebas de validacion pasaron."
        else error "Algunas pruebas de validacion fallaron."
