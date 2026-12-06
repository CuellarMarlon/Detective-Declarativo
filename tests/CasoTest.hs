import Caso
import Contexto
import Data.List (isInfixOf, isPrefixOf)
import System.Exit (exitFailure)

main :: IO ()
main = do
    let contexto = Contexto ["A", "B"] ["ana"] [("persona", ["ana"])] [("culpable", 1)]
        casoBueno = leerCaso "Caso de prueba" contexto
            ["B implica A", "no A", "culpable(ana)"]
            ["demostrar: no B", "buscar x en persona: culpable(x)"]
        errores = leerCaso "Caso con errores" contexto
            ["A y", "culpable(bruno)"]
            ["demostrar:", "buscar x en testigo: culpable(x)"]
        pruebas =
            [ ("leer un caso completo", case casoBueno of
                Right caso -> length (premisasCaso caso) == 3
                    && length (objetivosCaso caso) == 2 && null (validarCaso caso)
                Left _ -> False)
            , ("conservar ubicacion de errores", case errores of
                Left problemas -> all (\prefijo -> any (isPrefixOf prefijo) problemas)
                    ["Premisa 1:", "Premisa 2:", "Objetivo 1:", "Objetivo 2:"]
                Right _ -> False)
            , ("rechazar titulo vacio", tieneError "titulo" (leerCaso "  " contexto [] ["demostrar: A"]))
            , ("exigir objetivo", tieneError "al menos un objetivo" (leerCaso "Caso" contexto [] []))
            , ("mostrar contexto una sola vez", case leerCaso "Caso" (Contexto [] ["ana", "ana"] [] []) [] ["demostrar: A", "demostrar: B"] of
                Left problemas -> length (filter (isPrefixOf "Contexto:") problemas) == 1
                Right _ -> False)
            ]
    mapM_ mostrar pruebas
    if all snd pruebas then return () else exitFailure

tieneError :: String -> Either [String] Caso -> Bool
tieneError texto resultado = case resultado of
    Left problemas -> any (isInfixOf texto) problemas
    Right _ -> False

mostrar :: (String, Bool) -> IO ()
mostrar (nombre, exito) = putStrLn ((if exito then "OK: " else "ERROR: ") ++ nombre)
