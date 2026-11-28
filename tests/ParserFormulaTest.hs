import Formula
import ParserFormula (leerFormula)

-- Compara el resultado real con el resultado esperado.
comprobar :: String -> Either String Formula -> IO Bool
comprobar entrada esperado = do
    let obtenido = leerFormula entrada

    if obtenido == esperado
        then do
            putStrLn ("OK: " ++ entrada)
            return True
        else do
            putStrLn ("ERROR: " ++ entrada)
            putStrLn ("  Esperado: " ++ show esperado)
            putStrLn ("  Obtenido: " ++ show obtenido)
            return False

main :: IO ()
main = do
    resultados <- sequence
        [ comprobar "A"
            (Right (Proposicion "A"))

        , comprobar "no A"
            (Right (Negacion (Proposicion "A")))

        , comprobar "A y B"
            (Right (Conjuncion
                (Proposicion "A")
                (Proposicion "B")))

        , comprobar "A o B y C"
            (Right (Disyuncion
                (Proposicion "A")
                (Conjuncion
                    (Proposicion "B")
                    (Proposicion "C"))))

        , comprobar "(A o B) y C"
            (Right (Conjuncion
                (Disyuncion
                    (Proposicion "A")
                    (Proposicion "B"))
                (Proposicion "C")))

        , comprobar "A implica B implica C"
            (Right (Implicacion
                (Proposicion "A")
                (Implicacion
                    (Proposicion "B")
                    (Proposicion "C"))))

        , comprobar "A y"
            (Left "No se pudo leer la formula.")

        , comprobar "(A o B"
            (Left "No se pudo leer la formula.")
        
        , comprobar "culpable(ana)"
            (Right (Predicado "culpable"
                [Individuo "ana"]))

        , comprobar "ayudo(ana, bruno)"
            (Right (Predicado "ayudo"
                [Individuo "ana", Individuo "bruno"]))

        , comprobar "culpable(ana) implica no culpable(bruno)"
            (Right (Implicacion
                (Predicado "culpable" [Individuo "ana"])
                (Negacion
                    (Predicado "culpable" [Individuo "bruno"]))))

        , comprobar "ayudo(ana,)"
            (Left "No se pudo leer la formula.")
        ]

    if and resultados
        then putStrLn "\nTodas las pruebas del parser pasaron."
        else error "Algunas pruebas del parser fallaron."