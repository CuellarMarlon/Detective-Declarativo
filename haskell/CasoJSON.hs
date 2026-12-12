module CasoJSON
    ( guardarCaso
    , actualizarCaso
    , cargarCaso
    , listarCasos
    , codificarCaso
    , decodificarCaso
    , JSON(..)
    , leerJSON
    , jsonTexto
    ) where

import Caso
import Contexto
import Control.Exception (IOException, bracketOnError, evaluate, try)
import Data.Char (chr, digitToInt, isAlphaNum, isControl, isDigit, ord)
import Data.List (intercalate)
import Formula
import Objetivo
import System.Directory (createDirectoryIfMissing, doesDirectoryExist, doesFileExist, listDirectory, removeFile, renameFile)
import System.Environment (lookupEnv)
import System.FilePath ((</>), dropExtension, takeExtension)
import Numeric (showHex)
import System.IO (hClose, hPutStr, openTempFile)
import Text.ParserCombinators.ReadP
import Text.Read (readMaybe)

data JSON
    = Objeto [(String, JSON)]
    | Arreglo [JSON]
    | Cadena String
    | Numero Int
    deriving (Eq, Show)

codificarCaso :: Caso -> String
codificarCaso caso = jsonTexto (Objeto
    [ ("formato", Cadena "detective-declarativo")
    , ("version", Numero 1)
    , ("titulo", Cadena (tituloCaso caso))
    , ("contexto", codificarContexto (contextoCaso caso))
    , ("premisas", Arreglo (map codificarFormula (premisasCaso caso)))
    , ("objetivos", Arreglo (map codificarObjetivo (objetivosCaso caso)))
    ])

decodificarCaso :: String -> Either String Caso
decodificarCaso texto = do
    json <- leerJSON texto
    objeto <- comoObjeto json
    formato <- campoCadena "formato" objeto
    version <- campoNumero "version" objeto
    if formato /= "detective-declarativo" || version /= 1
        then Left "El archivo no es un caso compatible de Detective Declarativo."
        else do
            titulo <- campoCadena "titulo" objeto
            contextoJSON <- campo "contexto" objeto
            contexto <- decodificarContexto contextoJSON
            premisasJSON <- campoArreglo "premisas" objeto
            premisas <- mapM decodificarFormula premisasJSON
            objetivosJSON <- campoArreglo "objetivos" objeto
            objetivos <- mapM decodificarObjetivo objetivosJSON
            let caso = Caso titulo contexto premisas objetivos
                errores = validarCaso caso
            if null errores then Right caso else Left (unlines errores)

guardarCaso :: String -> Caso -> IO (Either String FilePath)
guardarCaso nombre caso = case validarNombre nombre of
    Left errorNombre -> return (Left errorNombre)
    Right nombreSeguro -> case validarCaso caso of
        errores@(_ : _) -> return (Left (unlines errores))
        [] -> do
            directorio <- directorioCasos
            resultado <- try $ do
                createDirectoryIfMissing True directorio
                let ruta = directorio </> (nombreSeguro ++ ".json")
                existe <- doesFileExist ruta
                if existe
                    then return Nothing
                    else writeFile ruta (codificarCaso caso) >> return (Just ruta)
            return $ case (resultado :: Either IOException (Maybe FilePath)) of
                Left problema -> Left (mostrarError "No se pudo guardar el caso" problema)
                Right Nothing -> Left "Ya existe un caso con ese nombre; elige otro."
                Right (Just ruta) -> Right ruta

-- Sustituye únicamente un expediente existente y validado, mediante un
-- archivo temporal en el mismo directorio para evitar escrituras parciales.
actualizarCaso :: String -> Caso -> IO (Either String FilePath)
actualizarCaso nombre caso = case validarNombre nombre of
    Left errorNombre -> return (Left errorNombre)
    Right nombreSeguro -> case validarCaso caso of
        errores@(_ : _) -> return (Left (unlines errores))
        [] -> do
            directorio <- directorioCasos
            resultado <- try $ do
                let ruta = directorio </> (nombreSeguro ++ ".json")
                existe <- doesFileExist ruta
                if not existe
                    then return Nothing
                    else do
                        bracketOnError (openTempFile directorio ".caso-temporal")
                            (\(temporal, manejador) -> do
                                hClose manejador `catchIO` return ()
                                removeFile temporal `catchIO` return ())
                            (\(temporal, manejador) -> do
                                hPutStr manejador (codificarCaso caso)
                                hClose manejador
                                renameFile temporal ruta)
                        return (Just ruta)
            return $ case (resultado :: Either IOException (Maybe FilePath)) of
                Left problema -> Left (mostrarError "No se pudo actualizar el caso" problema)
                Right Nothing -> Left "El caso que intentas actualizar ya no existe."
                Right (Just ruta) -> Right ruta

catchIO :: IO () -> IO () -> IO ()
catchIO operacion alternativa = do
    resultado <- try operacion :: IO (Either IOException ())
    case resultado of
        Left _ -> alternativa
        Right valor -> return valor

cargarCaso :: String -> IO (Either String Caso)
cargarCaso nombre = case validarNombre nombre of
    Left errorNombre -> return (Left errorNombre)
    Right nombreSeguro -> do
        directorio <- directorioCasos
        resultado <- try $ do
            contenido <- readFile (directorio </> (nombreSeguro ++ ".json"))
            _ <- evaluate (length contenido)
            return contenido
        return $ case resultado of
            Left errorArchivo -> Left (mostrarError "No se pudo abrir el caso" errorArchivo)
            Right contenido -> decodificarCaso contenido

listarCasos :: IO (Either String [String])
listarCasos = do
    directorio <- directorioCasos
    existe <- doesDirectoryExist directorio
    if not existe
        then return (Right [])
        else do
            resultado <- try (listDirectory directorio)
            return $ case resultado of
                Left errorDirectorio -> Left (mostrarError "No se pudieron listar los casos" errorDirectorio)
                Right archivos -> Right
                    [ dropExtension archivo
                    | archivo <- archivos
                    , takeExtension archivo == ".json"
                    ]

directorioCasos :: IO FilePath
directorioCasos = do
    personalizado <- lookupEnv "DETECTIVE_CASES_DIR"
    return (maybe "casos" id personalizado)

validarNombre :: String -> Either String String
validarNombre nombre
    | null nombre = Left "El nombre del archivo no puede estar vacío."
    | all (\caracter -> isAlphaNum caracter || caracter == '_' || caracter == '-') nombre = Right nombre
    | otherwise = Left "Usa solo letras, números, guion o guion bajo en el nombre del archivo."

mostrarError :: String -> IOException -> String
mostrarError prefijo problema = prefijo ++ ": " ++ show problema

codificarContexto :: Contexto -> JSON
codificarContexto contexto = Objeto
    [ ("proposiciones", cadenas (proposiciones contexto))
    , ("individuos", cadenas (individuos contexto))
    , ("categorias", Arreglo
        [Objeto [("nombre", Cadena nombre), ("miembros", cadenas miembros)]
        | (nombre, miembros) <- categorias contexto])
    , ("predicados", Arreglo
        [Objeto [("nombre", Cadena nombre), ("aridad", Numero aridad)]
        | (nombre, aridad) <- predicados contexto])
    ]

decodificarContexto :: JSON -> Either String Contexto
decodificarContexto json = do
    objeto <- comoObjeto json
    props <- campoCadenas "proposiciones" objeto
    inds <- campoCadenas "individuos" objeto
    categoriasJSON <- campoArreglo "categorias" objeto
    cats <- mapM decodificarCategoria categoriasJSON
    predicadosJSON <- campoArreglo "predicados" objeto
    preds <- mapM decodificarPredicado predicadosJSON
    return (Contexto props inds cats preds)

decodificarCategoria :: JSON -> Either String (String, [String])
decodificarCategoria json = do
    objeto <- comoObjeto json
    nombre <- campoCadena "nombre" objeto
    miembros <- campoCadenas "miembros" objeto
    return (nombre, miembros)

decodificarPredicado :: JSON -> Either String (String, Int)
decodificarPredicado json = do
    objeto <- comoObjeto json
    nombre <- campoCadena "nombre" objeto
    aridad <- campoNumero "aridad" objeto
    return (nombre, aridad)

codificarFormula :: Formula -> JSON
codificarFormula expresion = case expresion of
    Proposicion nombre -> nodo "proposicion" [("nombre", Cadena nombre)]
    Predicado nombre terminos -> nodo "predicado"
        [("nombre", Cadena nombre), ("terminos", Arreglo (map codificarTermino terminos))]
    Negacion formula -> nodo "negacion" [("formula", codificarFormula formula)]
    Conjuncion izquierda derecha -> codificarBinaria "conjuncion" izquierda derecha
    Disyuncion izquierda derecha -> codificarBinaria "disyuncion" izquierda derecha
    Implicacion izquierda derecha -> codificarBinaria "implicacion" izquierda derecha
    Equivalencia izquierda derecha -> codificarBinaria "equivalencia" izquierda derecha
    ParaTodo variable conjunto formula -> codificarCuantificador "paraTodo" variable conjunto formula
    Existe variable conjunto formula -> codificarCuantificador "existe" variable conjunto formula

decodificarFormula :: JSON -> Either String Formula
decodificarFormula json = do
    objeto <- comoObjeto json
    etiqueta <- campoCadena "tipo" objeto
    case etiqueta of
        "proposicion" -> Proposicion <$> campoCadena "nombre" objeto
        "predicado" -> do
            nombre <- campoCadena "nombre" objeto
            terminosJSON <- campoArreglo "terminos" objeto
            Predicado nombre <$> mapM decodificarTermino terminosJSON
        "negacion" -> Negacion <$> (campo "formula" objeto >>= decodificarFormula)
        "conjuncion" -> decodificarBinaria objeto Conjuncion
        "disyuncion" -> decodificarBinaria objeto Disyuncion
        "implicacion" -> decodificarBinaria objeto Implicacion
        "equivalencia" -> decodificarBinaria objeto Equivalencia
        "paraTodo" -> decodificarCuantificador objeto ParaTodo
        "existe" -> decodificarCuantificador objeto Existe
        _ -> Left ("Tipo de fórmula desconocido en el archivo: " ++ etiqueta)

codificarTermino :: Termino -> JSON
codificarTermino (Individuo nombre) = nodo "individuo" [("nombre", Cadena nombre)]
codificarTermino (Variable nombre) = nodo "variable" [("nombre", Cadena nombre)]

decodificarTermino :: JSON -> Either String Termino
decodificarTermino json = do
    objeto <- comoObjeto json
    etiqueta <- campoCadena "tipo" objeto
    nombre <- campoCadena "nombre" objeto
    case etiqueta of
        "individuo" -> Right (Individuo nombre)
        "variable" -> Right (Variable nombre)
        _ -> Left ("Tipo de término desconocido en el archivo: " ++ etiqueta)

codificarObjetivo :: Objetivo -> JSON
codificarObjetivo objetivo = case objetivo of
    Demostrar formula -> nodo "demostrar" [("formula", codificarFormula formula)]
    Posibilidad formula -> nodo "posibilidad" [("formula", codificarFormula formula)]
    Buscar variable conjunto formula -> nodo "buscar"
        [("variable", Cadena variable), ("conjunto", Cadena conjunto),
         ("formula", codificarFormula formula)]

decodificarObjetivo :: JSON -> Either String Objetivo
decodificarObjetivo json = do
    objeto <- comoObjeto json
    etiqueta <- campoCadena "tipo" objeto
    case etiqueta of
        "demostrar" -> Demostrar <$> (campo "formula" objeto >>= decodificarFormula)
        "posibilidad" -> Posibilidad <$> (campo "formula" objeto >>= decodificarFormula)
        "buscar" -> do
            variable <- campoCadena "variable" objeto
            conjunto <- campoCadena "conjunto" objeto
            formula <- campo "formula" objeto >>= decodificarFormula
            return (Buscar variable conjunto formula)
        _ -> Left ("Tipo de objetivo desconocido en el archivo: " ++ etiqueta)

codificarBinaria :: String -> Formula -> Formula -> JSON
codificarBinaria etiqueta izquierda derecha = nodo etiqueta
    [("izquierda", codificarFormula izquierda), ("derecha", codificarFormula derecha)]

decodificarBinaria :: [(String, JSON)] -> (Formula -> Formula -> Formula) -> Either String Formula
decodificarBinaria objeto constructor = do
    izquierda <- campo "izquierda" objeto >>= decodificarFormula
    derecha <- campo "derecha" objeto >>= decodificarFormula
    return (constructor izquierda derecha)

codificarCuantificador :: String -> String -> String -> Formula -> JSON
codificarCuantificador etiqueta variable conjunto formula = nodo etiqueta
    [("variable", Cadena variable), ("conjunto", Cadena conjunto),
     ("formula", codificarFormula formula)]

decodificarCuantificador :: [(String, JSON)] -> (String -> String -> Formula -> Formula) -> Either String Formula
decodificarCuantificador objeto constructor = do
    variable <- campoCadena "variable" objeto
    conjunto <- campoCadena "conjunto" objeto
    formula <- campo "formula" objeto >>= decodificarFormula
    return (constructor variable conjunto formula)

nodo :: String -> [(String, JSON)] -> JSON
nodo etiqueta campos = Objeto (("tipo", Cadena etiqueta) : campos)

cadenas :: [String] -> JSON
cadenas = Arreglo . map Cadena

campo :: String -> [(String, JSON)] -> Either String JSON
campo nombre objeto = maybe (Left ("Falta el campo '" ++ nombre ++ "' en el JSON.")) Right
    (lookup nombre objeto)

campoCadena :: String -> [(String, JSON)] -> Either String String
campoCadena nombre objeto = campo nombre objeto >>= comoCadena

campoNumero :: String -> [(String, JSON)] -> Either String Int
campoNumero nombre objeto = campo nombre objeto >>= comoNumero

campoCadenas :: String -> [(String, JSON)] -> Either String [String]
campoCadenas nombre objeto = campo nombre objeto >>= comoArreglo >>= mapM comoCadena

campoArreglo :: String -> [(String, JSON)] -> Either String [JSON]
campoArreglo nombre objeto = campo nombre objeto >>= comoArreglo

comoObjeto :: JSON -> Either String [(String, JSON)]
comoObjeto (Objeto objeto) = Right objeto
comoObjeto _ = Left "Se esperaba un objeto JSON."

comoArreglo :: JSON -> Either String [JSON]
comoArreglo (Arreglo arreglo) = Right arreglo
comoArreglo _ = Left "Se esperaba una lista JSON."

comoCadena :: JSON -> Either String String
comoCadena (Cadena texto) = Right texto
comoCadena _ = Left "Se esperaba un texto JSON."

comoNumero :: JSON -> Either String Int
comoNumero (Numero numero) = Right numero
comoNumero _ = Left "Se esperaba un número JSON."

jsonTexto :: JSON -> String
jsonTexto json = case json of
    Objeto campos -> "{" ++ intercalate "," [jsonCadena clave ++ ":" ++ jsonTexto valor | (clave, valor) <- campos] ++ "}"
    Arreglo elementos -> "[" ++ intercalate "," (map jsonTexto elementos) ++ "]"
    Cadena texto -> jsonCadena texto
    Numero numero -> show numero

jsonCadena :: String -> String
jsonCadena texto = '"' : concatMap escapar texto ++ "\""
  where
    escapar '"' = "\\\""
    escapar '\\' = "\\\\"
    escapar '\b' = "\\b"
    escapar '\f' = "\\f"
    escapar '\n' = "\\n"
    escapar '\r' = "\\r"
    escapar '\t' = "\\t"
    escapar caracter
        | isControl caracter = "\\u" ++ replicate (4 - length hexadecimal) '0' ++ hexadecimal
        | otherwise = [caracter]
      where hexadecimal = showHex (ord caracter) ""

leerJSON :: String -> Either String JSON
leerJSON texto = case [valor | (valor, resto) <- readP_to_S (espacios *> jsonValor <* espacios <* eof) texto, null resto] of
    [] -> Left "El archivo no contiene JSON válido."
    valores -> Right (last valores)

jsonValor :: ReadP JSON
jsonValor = jsonObjeto +++ jsonArreglo +++ (Cadena <$> jsonCadenaParser) +++ jsonNumero

jsonObjeto :: ReadP JSON
jsonObjeto = Objeto <$> entre (simbolo '{') (simbolo '}') (separados jsonPar (simbolo ','))

jsonPar :: ReadP (String, JSON)
jsonPar = do
    clave <- jsonCadenaParser
    _ <- simbolo ':'
    valor <- jsonValor
    return (clave, valor)

jsonArreglo :: ReadP JSON
jsonArreglo = Arreglo <$> entre (simbolo '[') (simbolo ']') (separados jsonValor (simbolo ','))

jsonNumero :: ReadP JSON
jsonNumero = do
    digitos <- munch1 isDigit
    return (Numero (read digitos))

jsonCadenaParser :: ReadP String
jsonCadenaParser = between (char '"') (char '"') (concat <$> many jsonCaracter)

jsonCaracter :: ReadP String
jsonCaracter = do
    caracter <- get
    case caracter of
        '"' -> pfail
        '\\' -> jsonEscape
        _ | isControl caracter -> pfail
          | otherwise -> return [caracter]

jsonEscape :: ReadP String
jsonEscape = do
    caracter <- get
    case caracter of
        '"' -> return "\""
        '\\' -> return "\\"
        '/' -> return "/"
        'b' -> return "\b"
        'f' -> return "\f"
        'n' -> return "\n"
        'r' -> return "\r"
        't' -> return "\t"
        'u' -> do
            digitos <- count 4 (satisfy esHex)
            return [chr (foldl (\acumulado digito -> acumulado * 16 + digitToInt digito) 0 digitos)]
        _ -> pfail
  where
    esHex caracter = caracter `elem` ("0123456789abcdefABCDEF" :: String)

entre :: ReadP apertura -> ReadP cierre -> ReadP a -> ReadP a
entre apertura cierre contenido = do
    _ <- apertura
    espacios
    valores <- contenido
    espacios
    _ <- cierre
    return valores

separados :: ReadP a -> ReadP separador -> ReadP [a]
separados contenido separador = sepBy (espacios *> contenido <* espacios) (espacios *> separador <* espacios)

simbolo :: Char -> ReadP Char
simbolo caracter = espacios *> char caracter <* espacios

espacios :: ReadP ()
espacios = skipSpaces
