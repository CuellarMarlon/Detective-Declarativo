import System.Exit (ExitCode(..))
import System.Process (readProcessWithExitCode)
import System.IO (hFlush, isEOF, stdout)

main :: IO ()
main = do
    putStrLn "=== DETECTIVE DECLARATIVO ==="
    putStrLn "Caso: desaparicion del prototipo"
    menu

menu :: IO ()
menu = do
    putStrLn "\n1. Ver personas con oportunidad"
    putStrLn "2. Detectar contradicciones"
    putStrLn "3. Explicar oportunidades"
    putStrLn "0. Salir"
    putStr "Opcion: "
    hFlush stdout
    fin <- isEOF
    if fin
        then putStrLn "\nHasta pronto."
        else do
            opcion <- getLine
            case opcion of
                "1" -> consultar "mostrar_personas_con_oportunidad" >> menu
                "2" -> consultar "mostrar_contradicciones" >> menu
                "3" -> consultar "explicar_oportunidades" >> menu
                "0" -> putStrLn "Hasta pronto."
                _   -> putStrLn "Opcion no valida." >> menu

consultar :: String -> IO ()
consultar consulta = do
    (codigo, resultado, errores) <-
        readProcessWithExitCode
            "swipl"
            [ "-q"
            , "-s", "prolog/caso_prototipo.pl"
            , "-g", consulta
            , "-t", "halt"
            ]
            ""
    case codigo of 
        ExitSuccess -> do
            if null (lines resultado)
                then putStrLn "No se encontraron resultados con los datos disponibles."
                else mapM_ putStrLn (lines resultado)
    
        ExitFailure _ -> do
            putStrLn "No se pudo completar la consulta a Prolog."
            putStrLn errores
