import System.Exit (ExitCode(..))
import System.Process (readProcessWithExitCode)

main :: IO ()
main = do
    putStrLn "=== DETECTIVE DECLARATIVO ==="
    putStrLn "Caso: desaparicion del prototipo"
    putStrLn ""

    (codigo, resultado, errores) <-
        readProcessWithExitCode
            "swipl"
            [ "-q"
            , "-s", "prolog/caso_prototipo.pl"
            , "-g", "mostrar_personas_con_oportunidad"
            , "-t", "halt"
            ]
            ""
    case codigo of 
        ExitSuccess -> do
            putStrLn "Personas con oportunidad documentada:"
            if null (lines resultado)
                then putStrLn "No se encontraron personas que cumplan la regla."
                else mapM_ putStrLn (lines resultado)
    
        ExitFailure _ -> do
            putStrLn "No se pudo completar la consulta a Prolog."
            putStrLn errores