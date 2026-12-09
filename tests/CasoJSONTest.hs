import Caso
import CasoJSON
import Contexto
import Control.Exception (bracket, finally)
import Formula
import Objetivo
import System.Directory (createDirectory, getTemporaryDirectory, removeFile, removePathForcibly)
import System.Environment (lookupEnv, setEnv, unsetEnv)
import System.Exit (exitFailure)
import System.IO (hClose, openTempFile)

main :: IO ()
main = do
    let contexto = Contexto ["A"] ["ana", "bruno"]
            [("persona", ["ana", "bruno"])] [("culpable", 1), ("ayudo", 2)]
        caso = Caso "Caso: \"la llave\" — revisión" contexto
            [ Implicacion
                (ParaTodo "x" "persona"
                    (Predicado "culpable" [Variable "x"]))
                (Predicado "culpable" [Individuo "ana"])
            , Predicado "ayudo" [Individuo "ana", Individuo "bruno"]
            ]
            [ Demostrar (Predicado "culpable" [Individuo "ana"])
            , Buscar "y" "persona" (Predicado "culpable" [Variable "y"])
            , Posibilidad (Proposicion "A")
            ]
        roundTrip = decodificarCaso (codificarCaso caso) == Right caso
        documentoCorrupto = esError (decodificarCaso "{ esto no es json }")
    nombreInvalido <- esErrorIO (guardarCaso "../escape" caso)
    guardarYCargar caso >>= \roundTripArchivo -> do
        let pruebas =
                [ ("codificar y volver a leer un caso", roundTrip)
                , ("rechazar JSON corrupto", documentoCorrupto)
                , ("rechazar nombres de archivo inseguros", nombreInvalido)
                , ("guardar, listar y abrir caso", roundTripArchivo)
                ]
        mapM_ mostrar pruebas
        if all snd pruebas then return () else exitFailure

guardarYCargar :: Caso -> IO Bool
guardarYCargar caso = do
    temporal <- getTemporaryDirectory
    bracket
        (do
            (ruta, manejador) <- openTempFile temporal "detective-casos"
            hClose manejador
            removeFile ruta
            createDirectory ruta
            return ruta)
        removePathForcibly
        (\directorio -> do
            variableAnterior <- lookupEnv "DETECTIVE_CASES_DIR"
            setEnv "DETECTIVE_CASES_DIR" directorio
            (do
                guardado <- guardarCaso "caso_1" caso
                repetido <- guardarCaso "caso_1" caso { tituloCaso = "otro" }
                cargado <- cargarCaso "caso_1"
                lista <- listarCasos
                return (case (guardado, cargado, lista) of
                    (Right _, Right recuperado, Right ["caso_1"]) ->
                        recuperado == caso && esError repetido
                    _ -> False))
                `finally` restaurar variableAnterior)
  where
    restaurar Nothing = unsetEnv "DETECTIVE_CASES_DIR"
    restaurar (Just valor) = setEnv "DETECTIVE_CASES_DIR" valor

esError :: Either a b -> Bool
esError (Left _) = True
esError (Right _) = False

esErrorIO :: IO (Either a b) -> IO Bool
esErrorIO accion = do
    resultado <- accion
    return (esError resultado)

mostrar :: (String, Bool) -> IO ()
mostrar (nombre, exito) = putStrLn ((if exito then "OK: " else "ERROR: ") ++ nombre)
