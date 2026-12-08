module PrologBridge
    ( EstadoLogico(..)
    , Respuesta(..)
    , resolverObjetivo
    , analizarFormula
    , demostrarProposicional
    , demostrarFormula
    ) where

import Contexto
import Data.List (intercalate)
import Formula
import Objetivo
import System.Exit (ExitCode(..))
import System.Process (readProcessWithExitCode)
import ValidarContexto (validarContexto)
import ValidarFormula (validarFormula)

data EstadoLogico
    = Deducida
    | NegacionDeducida
    | Indeterminada
    | PremisasInconsistentes
    deriving (Eq, Show)

data Respuesta
    = RespuestaDemostracion EstadoLogico
    | RespuestaPosibilidad Bool
    | RespuestaInconsistente
    | RespuestaBusqueda [(String, EstadoLogico)]
    deriving (Eq, Show)

-- Analiza una conclusion usando el motor de logica de predicados finitos.
analizarFormula :: Contexto -> [Formula] -> Formula -> IO (Either String EstadoLogico)
analizarFormula contexto premisas consulta = do
    let errores =
            validarContexto contexto
            ++ concatMap (validarFormula contexto) premisas
            ++ validarFormula contexto consulta
    if not (null errores)
        then return (Left (unlines errores))
        else do
            resultado <- ejecutarMotor contexto premisas consulta
            return (resultado >>= convertirEstado)

-- Busca una prueba formal proposicional usando las reglas implementadas.
demostrarProposicional :: [Formula] -> Formula -> IO (Either String [String])
demostrarProposicional premisas meta
    | not (all esProposicional (meta : premisas)) =
        return (Left "La demostracion formal de predicados aun no esta implementada.")
    | otherwise = do
        let objetivo = "demostrador_proposicional:demostrar("
                ++ prologLista (map formulaProlog premisas) ++ ","
                ++ formulaProlog meta ++ ",Prueba),"
                ++ "demostrador_proposicional:imprimir_prueba(Prueba)"
        (codigo, salida, errores) <- readProcessWithExitCode
            "swipl"
            ["-q", "-s", "prolog/demostrador_proposicional.pl", "-g", objetivo, "-t", "halt"]
            ""
        case codigo of
            ExitFailure _ -> return (Left (if null errores then salida else errores))
            ExitSuccess -> case filter (not . null) (lines salida) of
                [] -> return (Left "No se encontro una demostracion con las reglas actuales.")
                pasos -> return (Right pasos)

demostrarFormula :: Contexto -> [Formula] -> Formula -> IO (Either String [String])
demostrarFormula contexto premisas meta
    | all esProposicional (meta : premisas) = demostrarProposicional premisas meta
    | otherwise = do
        let errores = validarContexto contexto
                ++ concatMap (validarFormula contexto) premisas
                ++ validarFormula contexto meta
        if not (null errores)
            then return (Left (unlines errores))
            else do
                let dominios = prologLista
                        [prologAtomo nombre ++ "-" ++ prologLista (map prologAtomo miembros)
                        | (nombre, miembros) <- categorias contexto]
                    objetivo = "demostrador_proposicional:demostrar_predicados("
                        ++ dominios ++ "," ++ prologLista (map formulaProlog premisas)
                        ++ "," ++ formulaProlog meta ++ ",Prueba),"
                        ++ "demostrador_proposicional:imprimir_prueba(Prueba)"
                ejecutarDemostrador objetivo

ejecutarDemostrador :: String -> IO (Either String [String])
ejecutarDemostrador objetivo = do
    (codigo, salida, errores) <- readProcessWithExitCode
        "swipl"
        ["-q", "-s", "prolog/demostrador_proposicional.pl", "-g", objetivo, "-t", "halt"]
        ""
    case codigo of
        ExitFailure _ -> return (Left (if null errores then salida else errores))
        ExitSuccess -> case filter (not . null) (lines salida) of
            [] -> return (Left "No se encontro una demostracion con las reglas actuales.")
            pasos -> return (Right pasos)

resolverObjetivo :: Contexto -> [Formula] -> Objetivo -> IO (Either String Respuesta)
resolverObjetivo contexto premisas objetivo = do
    let errores =
            validarContexto contexto
            ++ concatMap (validarFormula contexto) premisas
            ++ validarContenidoObjetivo contexto objetivo
    if not (null errores)
        then return (Left (unlines errores))
        else case objetivo of
            Demostrar formula -> do
                resultado <- ejecutarMotor contexto premisas formula
                return (RespuestaDemostracion <$> (resultado >>= convertirEstado))
            Posibilidad formula -> do
                resultado <- ejecutarMotor contexto premisas formula
                return $ do
                    estado <- resultado >>= convertirEstado
                    case estado of
                        PremisasInconsistentes -> Right RespuestaInconsistente
                        NegacionDeducida -> Right (RespuestaPosibilidad False)
                        _ -> Right (RespuestaPosibilidad True)
            Buscar variable categoria formula -> do
                let miembros = maybe [] id (lookup categoria (categorias contexto))
                resultados <- mapM
                    (\individuo -> do
                        respuesta <- ejecutarMotor contexto premisas
                            (sustituirVariable variable individuo formula)
                        return (individuo, respuesta))
                    miembros
                return $ do
                    estados <- mapM (\(individuo, resultado) ->
                        (\estado -> (individuo, estado)) <$> (resultado >>= convertirEstado)) resultados
                    Right (RespuestaBusqueda estados)

ejecutarMotor :: Contexto -> [Formula] -> Formula -> IO (Either String String)
ejecutarMotor contexto premisas consulta = do
    let dominios = prologLista
            [ prologAtomo nombre ++ "-" ++ prologLista (map prologAtomo miembros)
            | (nombre, miembros) <- categorias contexto
            ]
        premisasProlog = prologLista (map formulaProlog premisas)
        consultaProlog = formulaProlog consulta
        objetivo = "logica_predicados:analizar(" ++ dominios ++ ","
            ++ premisasProlog ++ "," ++ consultaProlog ++ ",Resultado),"
            ++ "write(Resultado),nl"
    (codigo, salida, errores) <- readProcessWithExitCode
        "swipl"
        [ "-q"
        , "-s", "prolog/logica_predicados.pl"
        , "-g", objetivo
        , "-t", "halt"
        ]
        ""
    case codigo of
        ExitSuccess -> case filter (not . null) (lines salida) of
            [resultado] -> return (Right resultado)
            _ -> return (Left "El motor Prolog no devolvio un resultado reconocible.")
        ExitFailure _ -> return (Left (if null errores then salida else errores))

convertirEstado :: String -> Either String EstadoLogico
convertirEstado "se_deduce" = Right Deducida
convertirEstado "se_deduce_negacion" = Right NegacionDeducida
convertirEstado "indeterminada" = Right Indeterminada
convertirEstado "inconsistente" = Right PremisasInconsistentes
convertirEstado resultado = Left ("Resultado desconocido del motor Prolog: " ++ resultado)

esProposicional :: Formula -> Bool
esProposicional expresion = case expresion of
    Proposicion _ -> True
    Predicado _ _ -> False
    Negacion formula -> esProposicional formula
    Conjuncion izquierda derecha -> ambas izquierda derecha
    Disyuncion izquierda derecha -> ambas izquierda derecha
    Implicacion izquierda derecha -> ambas izquierda derecha
    Equivalencia izquierda derecha -> ambas izquierda derecha
    ParaTodo _ _ _ -> False
    Existe _ _ _ -> False
  where
    ambas izquierda derecha = esProposicional izquierda && esProposicional derecha

formulaProlog :: Formula -> String
formulaProlog expresion = case expresion of
    Proposicion nombre -> "prop(" ++ prologAtomo nombre ++ ")"
    Predicado nombre argumentos ->
        "pred(" ++ prologAtomo nombre ++ "," ++ prologLista (map terminoProlog argumentos) ++ ")"
    Negacion formula -> "neg(" ++ formulaProlog formula ++ ")"
    Conjuncion izquierda derecha -> binario "conj" izquierda derecha
    Disyuncion izquierda derecha -> binario "disy" izquierda derecha
    Implicacion izquierda derecha -> binario "implica" izquierda derecha
    Equivalencia izquierda derecha -> binario "equiv" izquierda derecha
    ParaTodo variable conjunto formula -> cuantificador "forall" variable conjunto formula
    Existe variable conjunto formula -> cuantificador "exists" variable conjunto formula
  where
    binario operador izquierda derecha =
        operador ++ "(" ++ formulaProlog izquierda ++ "," ++ formulaProlog derecha ++ ")"
    cuantificador operador variable conjunto formula =
        operador ++ "(" ++ prologAtomo variable ++ "," ++ prologAtomo conjunto
            ++ "," ++ formulaProlog formula ++ ")"

terminoProlog :: Termino -> String
terminoProlog (Individuo nombre) = prologAtomo nombre
terminoProlog (Variable nombre) = "var(" ++ prologAtomo nombre ++ ")"

prologLista :: [String] -> String
prologLista elementos = "[" ++ intercalate "," elementos ++ "]"

-- Los identificadores se citan siempre para evitar que el texto se interprete como codigo.
prologAtomo :: String -> String
prologAtomo texto = "'" ++ concatMap escapar texto ++ "'"
  where
    escapar '\\' = "\\\\"
    escapar '\'' = "\\'"
    escapar caracter = [caracter]

sustituirVariable :: String -> String -> Formula -> Formula
sustituirVariable buscada individuo = sustituir []
  where
    sustituir ligadas expresion = case expresion of
        Proposicion nombre -> Proposicion nombre
        Predicado nombre argumentos ->
            Predicado nombre (map (sustituirTermino ligadas) argumentos)
        Negacion formula -> Negacion (sustituir ligadas formula)
        Conjuncion izquierda derecha -> binario Conjuncion ligadas izquierda derecha
        Disyuncion izquierda derecha -> binario Disyuncion ligadas izquierda derecha
        Implicacion izquierda derecha -> binario Implicacion ligadas izquierda derecha
        Equivalencia izquierda derecha -> binario Equivalencia ligadas izquierda derecha
        ParaTodo variable conjunto formula ->
            ParaTodo variable conjunto (sustituir (variable : ligadas) formula)
        Existe variable conjunto formula ->
            Existe variable conjunto (sustituir (variable : ligadas) formula)

    binario constructor ligadas izquierda derecha =
        constructor (sustituir ligadas izquierda) (sustituir ligadas derecha)

    sustituirTermino ligadas termino = case termino of
        Variable nombre
            | nombre == buscada && nombre `notElem` ligadas -> Individuo individuo
            | otherwise -> termino
        Individuo _ -> termino
