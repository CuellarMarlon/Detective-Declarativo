module Servicio (main) where

import Caso
import CasoJSON
import Contexto
import Control.Exception (IOException, catch)
import Data.List (intercalate, sort)
import Formula
import qualified Ejemplos
import Objetivo
import PrologBridge
import System.IO (hSetEncoding, stdin, stdout, utf8)

main :: IO ()
main = do
    hSetEncoding stdin utf8
    hSetEncoding stdout utf8
    entrada <- getContents
    respuesta <- (case leerJSON entrada of
        Left mensaje -> return (fallo mensaje)
        Right solicitud -> despachar solicitud)
        `catch` (\e -> return (fallo ("Error de acceso: " ++ show (e :: IOException))))
    putStrLn (jsonTexto respuesta)

despachar :: JSON -> IO JSON
despachar solicitud = case obtenerTexto "accion" solicitud of
    Left errorSolicitud -> return (fallo errorSolicitud)
    Right "ejemplos" -> return $ exito (Arreglo (map (ejemploJSON . snd) ejemplos))
    Right "catalogo" -> do
        nombres <- listarCasos
        case nombres of
            Left err -> return (fallo err)
            Right lista -> do
                cargados <- mapM (\nombre -> do
                    resultado <- cargarCaso nombre
                    return (nombre, resultado)) (sort lista)
                let propios = [Objeto [("titulo", Cadena (tituloCaso caso)),
                                       ("nombre", Cadena nombre), ("origen", Cadena "guardado"),
                                       ("caso", casoJSON caso)] | (nombre, Right caso) <- cargados]
                    errores = [Cadena (nombre ++ ": " ++ err) | (nombre, Left err) <- cargados]
                    preparados = [Objeto [("titulo", Cadena (tituloCaso caso)),
                                          ("origen", Cadena "ejemplo"), ("caso", casoJSON caso)]
                                 | (_, caso) <- ejemplos]
                return (exito (Objeto [("casos", Arreglo (preparados ++ propios)), ("errores", Arreglo errores)]))
    Right "listar" -> fmap (either fallo (exito . Arreglo . map Cadena . sort)) listarCasos
    Right "abrir" -> conNombre solicitud $ \nombre -> do
        resultado <- cargarCaso nombre
        return (either fallo (exito . casoJSON) resultado)
    Right "crear" -> return $ case casoDeEntrada solicitud of
        Left errores -> fallo errores
        Right caso -> exito (casoJSON caso)
    Right "guardar" -> case (obtenerTexto "nombre" solicitud, obtenerCaso solicitud) of
        (Right nombre, Right caso) -> do
            resultado <- guardarCaso nombre caso
            return (either fallo (exito . Cadena) resultado)
        (Left err, _) -> return (fallo err)
        (_, Left err) -> return (fallo err)
    Right "actualizar" -> case (obtenerTexto "nombre" solicitud, obtenerCaso solicitud) of
        (Right nombre, Right caso) -> do
            resultado <- actualizarCaso nombre caso
            return (either fallo (exito . Cadena) resultado)
        (Left err, _) -> return (fallo err)
        (_, Left err) -> return (fallo err)
    Right "analizar" -> case (obtenerCaso solicitud, obtenerNumero "indice" solicitud) of
        (Right caso, Right indice) -> case elegir indice (objetivosCaso caso) of
            Nothing -> return (fallo "Objetivo fuera de rango.")
            Just objetivo -> do
                respuesta <- resolverObjetivo (contextoCaso caso) (premisasCaso caso) objetivo
                return (either fallo (exito . respuestaJSON) respuesta)
        (Left err, _) -> return (fallo err)
        (_, Left err) -> return (fallo err)
    Right "explicar" -> case (obtenerCaso solicitud, obtenerNumero "indice" solicitud) of
        (Right caso, Right indice) -> case elegir indice (objetivosCaso caso) of
            Nothing -> return (fallo "Objetivo fuera de rango.")
            Just objetivo -> do
                respuesta <- resolverObjetivo (contextoCaso caso) (premisasCaso caso) objetivo
                case respuesta of
                    Left err -> return (fallo err)
                    Right resultado -> do
                        explicacion <- explicar caso objetivo resultado
                        return (either fallo (exito . Arreglo . map Cadena) explicacion)
        (Left err, _) -> return (fallo err)
        (_, Left err) -> return (fallo err)
    Right _ -> return (fallo "Acción desconocida.")

ejemplos :: [(String, Caso)]
ejemplos =
    [ ("intro", Ejemplos.casoProposicional)
    , ("predicados", Ejemplos.casoPredicados)
    , ("goodman", Ejemplos.casoGoodman)
    , ("holmes", Ejemplos.casoHolmesWatson)
    , ("red", Ejemplos.casoRedSospechosos)
    , ("confianza", Ejemplos.casoOrdenCuantificadores)
    , ("craig", Ejemplos.casoCraigSiete)
    ]

ejemploJSON :: Caso -> JSON
ejemploJSON caso = Objeto
    [("titulo", Cadena (tituloCaso caso)), ("caso", casoJSON caso)]

casoJSON :: Caso -> JSON
casoJSON caso = case leerJSON (codificarCaso caso) of
    Right json -> json
    Left _ -> Objeto []

casoDeEntrada :: JSON -> Either String Caso
casoDeEntrada solicitud = do
    titulo <- obtenerTexto "titulo" solicitud
    props <- obtenerListaTextos "proposiciones" solicitud
    inds <- obtenerListaTextos "individuos" solicitud
    cats <- obtenerTexto "categorias" solicitud
    preds <- obtenerTexto "predicados" solicitud
    premisas <- obtenerListaTextos "premisas" solicitud
    objetivos <- obtenerListaTextos "objetivos" solicitud
    let contexto = Contexto props inds (Ejemplos.parsearCategorias cats) (Ejemplos.parsearPredicados preds)
    case leerCaso titulo contexto premisas objetivos of
        Left errores -> Left (intercalate "\n" errores)
        Right caso -> Right caso

obtenerCaso :: JSON -> Either String Caso
obtenerCaso solicitud = obtener "caso" solicitud >>= decodificarCaso . jsonTexto

obtener :: String -> JSON -> Either String JSON
obtener clave (Objeto campos) = maybe (Left ("Falta el campo: " ++ clave)) Right (lookup clave campos)
obtener _ _ = Left "Se esperaba un objeto JSON."

obtenerTexto :: String -> JSON -> Either String String
obtenerTexto clave objeto = do
    valor <- obtener clave objeto
    case valor of
        Cadena texto -> Right texto
        _ -> Left ("Se esperaba texto en: " ++ clave)

obtenerNumero :: String -> JSON -> Either String Int
obtenerNumero clave objeto = do
    valor <- obtener clave objeto
    case valor of
        Numero numero -> Right numero
        _ -> Left ("Se esperaba un número en: " ++ clave)

obtenerListaTextos :: String -> JSON -> Either String [String]
obtenerListaTextos clave objeto = do
    valor <- obtener clave objeto
    case valor of
        Arreglo valores -> mapM comoTexto valores
        _ -> Left ("Se esperaba una lista en: " ++ clave)
  where
    comoTexto (Cadena texto) = Right texto
    comoTexto _ = Left ("Se esperaba texto en la lista: " ++ clave)

elegir :: Int -> [a] -> Maybe a
elegir indice lista
    | indice < 0 = Nothing
    | otherwise = case drop indice lista of
        elemento : _ -> Just elemento
        [] -> Nothing

conNombre :: JSON -> (String -> IO JSON) -> IO JSON
conNombre solicitud accion = either (return . fallo) accion (obtenerTexto "nombre" solicitud)

exito :: JSON -> JSON
exito dato = Objeto [("ok", Numero 1), ("dato", dato)]

fallo :: String -> JSON
fallo mensaje = Objeto [("ok", Numero 0), ("error", Cadena mensaje)]

respuestaJSON :: Respuesta -> JSON
respuestaJSON respuesta = case respuesta of
    RespuestaDemostracion estado -> Objeto [("tipo", Cadena "demostracion"), ("estado", Cadena (estadoTexto estado))]
    RespuestaPosibilidad posible -> Objeto [("tipo", Cadena "posibilidad"), ("estado", Cadena (if posible then "posible" else "imposible"))]
    RespuestaInconsistente -> Objeto [("tipo", Cadena "inconsistente"), ("estado", Cadena "inconsistente")]
    RespuestaBusqueda resultados -> Objeto [("tipo", Cadena "busqueda"),
        ("individuos", Arreglo [Objeto [("nombre", Cadena n), ("estado", Cadena (estadoTexto s))] | (n,s) <- resultados])]

estadoTexto :: EstadoLogico -> String
estadoTexto Deducida = "deducida"
estadoTexto NegacionDeducida = "negacion_deducida"
estadoTexto Indeterminada = "indeterminada"
estadoTexto PremisasInconsistentes = "inconsistente"

explicar :: Caso -> Objetivo -> Respuesta -> IO (Either String [String])
explicar caso objetivo respuesta = case (objetivo, respuesta) of
    (Demostrar f, RespuestaDemostracion estado) -> explicacionEstado f estado
    (Posibilidad f, RespuestaPosibilidad True) -> modelosFormula contexto premisas f
    (Posibilidad f, RespuestaPosibilidad False) -> demostrarFormula contexto premisas (Negacion f)
    (Buscar v _ f, RespuestaBusqueda resultados) -> do
        explicaciones <- mapM (\(nombre, estado) -> do
            resultado <- explicacionEstado (instanciarVariableBusqueda v nombre f) estado
            return (((nombre ++ ":") :) <$> resultado)) resultados
        return (concat <$> sequence explicaciones)
    _ -> conflicto
  where
    contexto = contextoCaso caso
    premisas = premisasCaso caso
    conflicto = do
        nucleo <- nucleoInconsistente contexto premisas
        return (map (\(n, f) -> "Premisa " ++ show n ++ ": " ++ Ejemplos.mostrarFormula f) <$> nucleo)
    explicacionEstado f Deducida = demostrarFormula contexto premisas f
    explicacionEstado f NegacionDeducida = demostrarFormula contexto premisas (Negacion f)
    explicacionEstado f Indeterminada = modelosFormula contexto premisas f
    explicacionEstado _ PremisasInconsistentes = conflicto
