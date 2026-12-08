import Caso
import Contexto
import Data.Char (isSpace)
import Formula
import Objetivo
import PrologBridge
import System.IO (hFlush, isEOF, stdout)

main :: IO ()
main = do
    putStrLn "╔══════════════════════════════════════════╗"
    putStrLn "║          DETECTIVE DECLARATIVO           ║"
    putStrLn "║  Problemas de lógica en Haskell y Prolog ║"
    putStrLn "╚══════════════════════════════════════════╝"
    menu

menu :: IO ()
menu = do
    putStrLn "\nElige un caso de ejemplo:"
    putStrLn "  1. Sospechosos A y B (lógica proposicional)"
    putStrLn "  2. Personas culpables (lógica de predicados)"
    putStrLn "  3. Crear un caso nuevo"
    putStrLn "  0. Salir"
    opcion <- leerOpcion "Opción: "
    case opcion of
        Nothing -> despedida
        Just "1" -> ejecutarCaso casoProposicional >> menu
        Just "2" -> ejecutarCaso casoPredicados >> menu
        Just "3" -> crearCaso >> menu
        Just "0" -> despedida
        Just _ -> putStrLn "Opción no válida." >> menu

leerOpcion :: String -> IO (Maybe String)
leerOpcion mensaje = do
    putStr mensaje
    hFlush stdout
    fin <- isEOF
    if fin then return Nothing else Just <$> getLine

despedida :: IO ()
despedida = putStrLn "\nHasta pronto."

crearCaso :: IO ()
crearCaso = do
    putStrLn "\n=== Crear un caso ==="
    titulo <- preguntar "Título del caso: "
    nombresProposiciones <- leerLista "Proposiciones (separadas por coma; vacío si no hay): "
    nombresIndividuos <- leerLista "Individuos (separados por coma; vacío si no hay): "
    textoCategorias <- preguntar
        "Categorías (ej. persona=ana,bruno;objeto=llave; vacío si no hay): "
    textoPredicados <- preguntar
        "Predicados (ej. culpable/1,ayudo/2; vacío si no hay): "
    textosPremisas <- leerBloque "Premisa (vacío para terminar): "
    textosObjetivos <- leerBloque "Objetivo (vacío para terminar): "
    let contexto = Contexto nombresProposiciones nombresIndividuos
            (parsearCategorias textoCategorias) (parsearPredicados textoPredicados)
    case leerCaso titulo contexto textosPremisas textosObjetivos of
        Left errores -> do
            putStrLn "\nNo se pudo crear el caso. Revisa estos problemas:"
            mapM_ (putStrLn . ("  - " ++)) errores
        Right caso -> ejecutarCaso caso

preguntar :: String -> IO String
preguntar mensaje = do
    putStr mensaje
    hFlush stdout
    fin <- isEOF
    if fin then return "" else getLine

leerLista :: String -> IO [String]
leerLista mensaje = do
    texto <- preguntar mensaje
    return (map limpiar (separar ',' texto))

leerBloque :: String -> IO [String]
leerBloque mensaje = do
    linea <- preguntar mensaje
    if all isSpace linea
        then return []
        else (linea :) <$> leerBloque mensaje

parsearCategorias :: String -> [(String, [String])]
parsearCategorias texto = map parsear (separar ';' texto)
  where
    parsear parte =
        let (nombre, resto) = break (== '=') parte
            miembros = case resto of
                [] -> []
                _ : valores -> map limpiar (separar ',' valores)
        in (limpiar nombre, miembros)

parsearPredicados :: String -> [(String, Int)]
parsearPredicados texto = map parsear (separar ',' texto)
  where
    parsear parte =
        let (nombre, resto) = break (== '/') parte
            aridad = case resto of
                [] -> 0
                _ : numero -> case reads numero of
                    [(valor, "")] -> valor
                    _ -> 0
        in (limpiar nombre, aridad)

separar :: Char -> String -> [String]
separar _ [] = []
separar delimitador texto =
    let (parte, resto) = break (== delimitador) texto
    in parte : case resto of
        [] -> []
        _ : restantes -> separar delimitador restantes

limpiar :: String -> String
limpiar = reverse . dropWhile isSpace . reverse . dropWhile isSpace

ejecutarCaso :: Caso -> IO ()
ejecutarCaso caso = do
    putStrLn ("\n=== " ++ tituloCaso caso ++ " ===")
    putStrLn "Premisas:"
    mapM_ (putStrLn . ("  • " ++) . mostrarFormula) (premisasCaso caso)
    putStrLn "\nObjetivos y resultados (análisis mediante modelos):"
    mapM_ (mostrarObjetivo caso) (zip [1 :: Int ..] (objetivosCaso caso))

mostrarObjetivo :: Caso -> (Int, Objetivo) -> IO ()
mostrarObjetivo caso (numero, objetivo) = do
    putStrLn ("\n" ++ show numero ++ ". " ++ mostrarObjetivoTexto objetivo)
    resultado <- resolverObjetivo (contextoCaso caso) (premisasCaso caso) objetivo
    case resultado of
        Left errorValidacion -> putStrLn ("   Error: " ++ errorValidacion)
        Right respuesta -> do
            mostrarRespuesta respuesta
            case (objetivo, respuesta) of
                (Demostrar formula, RespuestaDemostracion Deducida) ->
                    mostrarDemostracion (contextoCaso caso) (premisasCaso caso) formula
                _ -> return ()

mostrarDemostracion :: Contexto -> [Formula] -> Formula -> IO ()
mostrarDemostracion contexto premisas formula = do
    resultado <- demostrarFormula contexto premisas formula
    case resultado of
        Left mensaje -> putStrLn ("   " ++ mensaje)
        Right pasos -> do
            putStrLn "   Demostración formal encontrada:"
            mapM_ (putStrLn . ("     " ++)) pasos

mostrarRespuesta :: Respuesta -> IO ()
mostrarRespuesta (RespuestaDemostracion estado) =
    putStrLn ("   " ++ mostrarEstado estado)
mostrarRespuesta (RespuestaPosibilidad True) =
    putStrLn "   Sí, la situación es posible según las premisas."
mostrarRespuesta (RespuestaPosibilidad False) =
    putStrLn "   No, la situación no es posible según las premisas."
mostrarRespuesta RespuestaInconsistente =
    putStrLn "   No se puede evaluar: las premisas son inconsistentes."
mostrarRespuesta (RespuestaBusqueda resultados) =
    mapM_ mostrarPersona resultados
  where
    mostrarPersona (individuo, estado) =
        putStrLn ("   " ++ individuo ++ ": " ++ mostrarEstado estado)

mostrarEstado :: EstadoLogico -> String
mostrarEstado Deducida = "La conclusión se deduce de las premisas."
mostrarEstado NegacionDeducida = "Las premisas implican que la conclusión es falsa."
mostrarEstado Indeterminada = "Las premisas no determinan esta conclusión."
mostrarEstado PremisasInconsistentes = "Las premisas son inconsistentes."

mostrarObjetivoTexto :: Objetivo -> String
mostrarObjetivoTexto (Demostrar formula) = "Demostrar: " ++ mostrarFormula formula
mostrarObjetivoTexto (Posibilidad formula) = "Posibilidad: " ++ mostrarFormula formula
mostrarObjetivoTexto (Buscar variable conjunto formula) =
    "Buscar " ++ variable ++ " en " ++ conjunto ++ ": " ++ mostrarFormula formula

mostrarFormula :: Formula -> String
mostrarFormula expresion = case expresion of
    Proposicion nombre -> nombre
    Predicado nombre terminos -> nombre ++ "(" ++ unir (map mostrarTermino terminos) ++ ")"
    Negacion formula -> "no " ++ mostrarFormulaAtomica formula
    Conjuncion izquierda derecha -> binaria "y" izquierda derecha
    Disyuncion izquierda derecha -> binaria "o" izquierda derecha
    Implicacion izquierda derecha -> binaria "implica" izquierda derecha
    Equivalencia izquierda derecha -> binaria "si_y_solo_si" izquierda derecha
    ParaTodo variable conjunto formula ->
        "para todo " ++ variable ++ " en " ++ conjunto ++ ": " ++ mostrarFormula formula
    Existe variable conjunto formula ->
        "existe " ++ variable ++ " en " ++ conjunto ++ ": " ++ mostrarFormula formula
  where
    binaria operador izquierda derecha =
        mostrarFormulaAtomica izquierda ++ " " ++ operador ++ " " ++ mostrarFormulaAtomica derecha

mostrarFormulaAtomica :: Formula -> String
mostrarFormulaAtomica formula = case formula of
    Proposicion _ -> mostrarFormula formula
    Predicado _ _ -> mostrarFormula formula
    Negacion _ -> mostrarFormula formula
    _ -> "(" ++ mostrarFormula formula ++ ")"

mostrarTermino :: Termino -> String
mostrarTermino (Individuo nombre) = nombre
mostrarTermino (Variable nombre) = nombre

unir :: [String] -> String
unir [] = ""
unir [elemento] = elemento
unir (elemento : resto) = elemento ++ ", " ++ unir resto

casoProposicional :: Caso
casoProposicional = Caso
    "Sospechosos A y B"
    (Contexto ["A", "B"] [] [] [])
    [ Implicacion (Proposicion "B") (Proposicion "A")
    , Negacion (Proposicion "A")
    ]
    [ Demostrar (Negacion (Proposicion "B"))
    , Posibilidad (Proposicion "B")
    ]

casoPredicados :: Caso
casoPredicados = Caso
    "Personas culpables"
    (Contexto [] ["ana", "bruno"] [("persona", ["ana", "bruno"])]
        [("culpable", 1), ("sospechoso", 1)])
    [ ParaTodo "x" "persona"
        (Implicacion
            (Predicado "culpable" [Variable "x"])
            (Predicado "sospechoso" [Variable "x"]))
    , Predicado "culpable" [Individuo "ana"]
    ]
    [ Demostrar (Predicado "sospechoso" [Individuo "ana"])
    , Buscar "y" "persona" (Predicado "culpable" [Variable "y"])
    ]
