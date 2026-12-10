import Caso
import CasoJSON (cargarCaso, guardarCaso, listarCasos)
import Contexto
import Data.Char (isSpace)
import Formula
import Objetivo
import PrologBridge
import System.IO (hFlush, hIsTerminalDevice, isEOF, stdout)

main :: IO ()
main = menu

menu :: IO ()
menu = do
    limpiarPantalla
    imprimirTitulo "DETECTIVE DECLARATIVO" "Casos de lógica proposicional y de predicados"
    putStrLn "\n  CASOS DE EJEMPLO"
    putStrLn "  [1] Sospechosos A y B       · Proposicional"
    putStrLn "  [2] Personas culpables      · Predicados"
    putStrLn "  [3] Biblioteca de problemas · 5 casos avanzados"
    putStrLn "\n  ACCIONES"
    putStrLn "  [4] Crear un caso propio"
    putStrLn "  [5] Abrir un caso guardado"
    putStrLn "  [R] Actualizar esta pantalla"
    putStrLn "  [0] Salir"
    putStrLn "\n  Elige un caso para ver sus premisas y resultados."
    opcion <- leerOpcion "\n  Selección: "
    case opcion of
        Nothing -> despedida
        Just "1" -> seleccionarCaso casoProposicional >> menu
        Just "2" -> seleccionarCaso casoPredicados >> menu
        Just "3" -> menuProblemas >> menu
        Just "4" -> crearCaso >> menu
        Just "5" -> abrirCaso >> menu
        Just "r" -> menu
        Just "R" -> menu
        Just "0" -> despedida
        Just _ -> do
            putStrLn "\n  Esa opción no existe. Intenta de nuevo."
            esperarContinuar
            menu

leerOpcion :: String -> IO (Maybe String)
leerOpcion mensaje = do
    putStr mensaje
    hFlush stdout
    fin <- isEOF
    if fin then return Nothing else Just <$> getLine

despedida :: IO ()
despedida = putStrLn "\n  Hasta pronto."

menuProblemas :: IO ()
menuProblemas = do
    limpiarPantalla
    imprimirTitulo "BIBLIOTECA DE PROBLEMAS" "Casos publicados y ejercicios de lógica"
    putStrLn "\n  [1] Nobles y cazadores · proposicional"
    putStrLn "  [2] Holmes y Watson · predicados"
    putStrLn "  [3] Red de sospechosos · relación simétrica"
    putStrLn "  [4] ¿Todos confían en alguien? · cuantificadores"
    putStrLn "  [5] Siete sospechosos de Craig · proposicional"
    putStrLn "  [0] Volver al menú principal"
    opcion <- leerOpcion "\n  Selección: "
    case opcion of
        Nothing -> return ()
        Just "1" -> seleccionarCaso casoGoodman
        Just "2" -> seleccionarCaso casoHolmesWatson
        Just "3" -> seleccionarCaso casoRedSospechosos
        Just "4" -> seleccionarCaso casoOrdenCuantificadores
        Just "5" -> seleccionarCaso casoCraigSiete
        Just "0" -> return ()
        Just _ -> do
            putStrLn "\n  Esa opción no existe."
            esperarContinuar
            menuProblemas

limpiarPantalla :: IO ()
limpiarPantalla = do
    interactiva <- hIsTerminalDevice stdout
    if interactiva then putStr "\ESC[2J\ESC[H" else putStrLn ""

imprimirTitulo :: String -> String -> IO ()
imprimirTitulo titulo subtitulo = do
    let ancho = max 48 (max (length titulo) (length subtitulo))
        bordeSuperior = "╭" ++ replicate (ancho + 4) '─' ++ "╮\n"
        lineaTitulo = "│  " ++ centrar ancho titulo ++ "  │\n"
        lineaSubtitulo = "│  " ++ subtitulo ++ replicate (ancho - length subtitulo) ' ' ++ "  │\n"
        bordeInferior = "╰" ++ replicate (ancho + 4) '─' ++ "╯"
    imprimirColor "\ESC[1;36m" bordeSuperior
    imprimirColor "\ESC[1;36m" lineaTitulo
    putStr lineaSubtitulo
    imprimirColor "\ESC[1;36m" bordeInferior
    putStrLn ""

centrar :: Int -> String -> String
centrar ancho texto =
    let espacios = max 0 (ancho - length texto)
        izquierda = espacios `div` 2
    in replicate izquierda ' ' ++ texto ++ replicate (espacios - izquierda) ' '

imprimirColor :: String -> String -> IO ()
imprimirColor codigo texto = do
    interactiva <- hIsTerminalDevice stdout
    if interactiva
        then putStr (codigo ++ texto ++ "\ESC[0m")
        else putStr texto

esperarContinuar :: IO ()
esperarContinuar = do
    _ <- leerOpcion "  Presiona Enter para continuar... "
    return ()

abrirCaso :: IO ()
abrirCaso = do
    limpiarPantalla
    imprimirTitulo "ABRIR UN CASO" "Casos guardados en formato JSON"
    casos <- listarCasos
    case casos of
        Left mensaje -> putStrLn ("\n  " ++ mensaje) >> esperarContinuar
        Right [] -> putStrLn "\n  Todavía no hay casos guardados." >> esperarContinuar
        Right nombres -> do
            putStrLn "\n  Casos disponibles:"
            mapM_ (putStrLn . ("  • " ++)) nombres
            nombre <- preguntar "\n  Nombre del caso: "
            resultado <- cargarCaso nombre
            case resultado of
                Left mensaje -> putStrLn ("\n  " ++ mensaje) >> esperarContinuar
                Right caso -> seleccionarCaso caso

seleccionarCaso :: Caso -> IO ()
seleccionarCaso caso = do
    limpiarPantalla
    imprimirTitulo (tituloCaso caso) "Vista previa del caso"
    let contexto = contextoCaso caso
    putStrLn "\n  DECLARACIONES"
    mostrarLista "Proposiciones" (proposiciones contexto)
    mostrarLista "Individuos" (individuos contexto)
    mostrarLista "Categorías" (map fst (categorias contexto))
    mostrarLista "Predicados" (map mostrarPredicado (predicados contexto))
    putStrLn "\n  PREMISAS"
    if null (premisasCaso caso)
        then putStrLn "  (No se introdujeron premisas.)"
        else mapM_ mostrarPremisa (zip [1 :: Int ..] (premisasCaso caso))
    putStrLn "\n  PREGUNTAS"
    mapM_ (putStrLn . ("  • " ++) . mostrarObjetivoTexto) (objetivosCaso caso)
    opcion <- leerOpcion "\n  [S] Resolver este caso  ·  [M] Volver: "
    case opcion of
        Just "s" -> ejecutarCaso caso
        Just "S" -> ejecutarCaso caso
        _ -> return ()

mostrarPredicado :: (String, Int) -> String
mostrarPredicado (nombre, aridad) = nombre ++ "/" ++ show aridad

crearCaso :: IO ()
crearCaso = do
    limpiarPantalla
    imprimirTitulo "CREAR UN CASO" "Paso 1 de 4 · Datos del caso"
    titulo <- preguntar "Título del caso: "
    limpiarPantalla
    imprimirTitulo "CREAR UN CASO" "Paso 2 de 4 · Símbolos e individuos"
    nombresProposiciones <- leerLista "Proposiciones (separadas por coma; vacío si no hay): "
    nombresIndividuos <- leerLista "Individuos (separados por coma; vacío si no hay): "
    textoCategorias <- preguntar
        "Categorías (ej. persona=ana,bruno;objeto=llave; vacío si no hay): "
    textoPredicados <- preguntar
        "Predicados (ej. culpable/1,ayudo/2; vacío si no hay): "
    limpiarPantalla
    imprimirTitulo "CREAR UN CASO" "Paso 3 de 4 · Premisas"
    textosPremisas <- leerBloque "Premisa (vacío para terminar): "
    limpiarPantalla
    imprimirTitulo "CREAR UN CASO" "Paso 4 de 4 · Preguntas"
    textosObjetivos <- leerBloque "Objetivo (vacío para terminar): "
    let contexto = Contexto nombresProposiciones nombresIndividuos
            (parsearCategorias textoCategorias) (parsearPredicados textoPredicados)
    case leerCaso titulo contexto textosPremisas textosObjetivos of
        Left errores -> do
            limpiarPantalla
            imprimirTitulo "REVISAR EL CASO" "Hay datos que necesitan corrección"
            putStrLn "\nNo se pudo crear el caso. Revisa estos problemas:"
            mapM_ (putStrLn . ("  - " ++)) errores
            esperarContinuar
        Right caso -> do
            limpiarPantalla
            imprimirTitulo "REVISAR EL CASO" "Confirma antes de resolver"
            putStrLn ("\nTítulo: " ++ tituloCaso caso)
            putStrLn "\nDeclaraciones:"
            mostrarLista "Proposiciones" (proposiciones (contextoCaso caso))
            mostrarLista "Individuos" (individuos (contextoCaso caso))
            mostrarLista "Categorías" (map fst (categorias (contextoCaso caso)))
            mostrarLista "Predicados" (map fst (predicados (contextoCaso caso)))
            putStrLn "\nPremisas:"
            mapM_ (putStrLn . ("  • " ++) . mostrarFormula) (premisasCaso caso)
            putStrLn "\nObjetivos:"
            mapM_ (putStrLn . ("  • " ++) . mostrarObjetivoTexto) (objetivosCaso caso)
            confirmar <- leerOpcion "¿Resolver este caso? [S/n]: "
            case confirmar of
                Just "n" -> putStrLn "Caso descartado."
                Just "N" -> putStrLn "Caso descartado."
                _ -> do
                    guardar <- leerOpcion "¿Guardar una copia JSON del caso? [s/N]: "
                    case guardar of
                        Just "s" -> guardarCasoInteractivo caso
                        Just "S" -> guardarCasoInteractivo caso
                        _ -> return ()
                    ejecutarCaso caso

guardarCasoInteractivo :: Caso -> IO ()
guardarCasoInteractivo caso = do
    nombre <- preguntar "Nombre del archivo (sin extensión): "
    resultado <- guardarCaso nombre caso
    case resultado of
        Left mensaje -> putStrLn ("  No se guardó: " ++ mensaje)
        Right ruta -> putStrLn ("  Caso guardado en " ++ ruta)

mostrarLista :: String -> [String] -> IO ()
mostrarLista etiqueta elementos =
    putStrLn ("  " ++ etiqueta ++ ": " ++ if null elementos then "(ninguna)" else unir elementos)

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
    limpiarPantalla
    imprimirTitulo (tituloCaso caso) "Resumen y análisis del caso"
    putStrLn "\n  PREMISAS"
    if null (premisasCaso caso)
        then putStrLn "  (No se introdujeron premisas.)"
        else mapM_ mostrarPremisa (zip [1 :: Int ..] (premisasCaso caso))
    putStrLn "\n  OBJETIVOS Y RESULTADOS"
    mapM_ (mostrarObjetivo caso) (zip [1 :: Int ..] (objetivosCaso caso))
    putStrLn "\n  El análisis se basa en modelos; las pruebas formales disponibles se muestran aparte."
    opcion <- leerOpcion "\n  [R] Actualizar  ·  [G] Guardar  ·  [M] Menú  ·  [Enter] Volver: "
    case opcion of
        Just "r" -> ejecutarCaso caso
        Just "R" -> ejecutarCaso caso
        Just "g" -> guardarYVolver
        Just "G" -> guardarYVolver
        Just "m" -> return ()
        Just "M" -> return ()
        _ -> return ()
  where
    guardarYVolver = guardarCasoInteractivo caso >> esperarContinuar >> ejecutarCaso caso

mostrarPremisa :: (Int, Formula) -> IO ()
mostrarPremisa (numero, formula) =
    putStrLn ("  " ++ dosDigitos numero ++ ". " ++ mostrarFormula formula)

dosDigitos :: Int -> String
dosDigitos numero
    | numero < 10 = '0' : show numero
    | otherwise = show numero

mostrarObjetivo :: Caso -> (Int, Objetivo) -> IO ()
mostrarObjetivo caso (numero, objetivo) = do
    putStrLn ("\n  ┌─ " ++ dosDigitos numero ++ " · " ++ mostrarObjetivoTexto objetivo)
    resultado <- resolverObjetivo (contextoCaso caso) (premisasCaso caso) objetivo
    case resultado of
        Left errorValidacion -> putStrLn ("  │ Error: " ++ errorValidacion)
        Right respuesta -> do
            mostrarRespuesta respuesta
            explicar <- leerOpcion "  ¿Quieres ver la justificación? [s/N]: "
            case explicar of
                Just "s" -> mostrarJustificacion caso objetivo respuesta
                Just "S" -> mostrarJustificacion caso objetivo respuesta
                _ -> return ()

mostrarJustificacion :: Caso -> Objetivo -> Respuesta -> IO ()
mostrarJustificacion caso objetivo respuesta =
    case (objetivo, respuesta) of
        (Demostrar formula, RespuestaDemostracion Deducida) ->
            mostrarDemostracion (contextoCaso caso) (premisasCaso caso) formula
        (Demostrar formula, RespuestaDemostracion NegacionDeducida) ->
            mostrarDemostracion (contextoCaso caso) (premisasCaso caso) (Negacion formula)
        (Demostrar formula, RespuestaDemostracion Indeterminada) ->
            mostrarModelos (contextoCaso caso) (premisasCaso caso) formula
        (Posibilidad formula, RespuestaPosibilidad False) ->
            mostrarDemostracion (contextoCaso caso) (premisasCaso caso) (Negacion formula)
        (Posibilidad formula, RespuestaPosibilidad True) ->
            mostrarModelos (contextoCaso caso) (premisasCaso caso) formula
        (Buscar variable _ formula, RespuestaBusqueda resultados) -> do
            mapM_ (mostrarEvidenciaBusqueda (contextoCaso caso) (premisasCaso caso)
                variable formula) resultados
            if any ((== PremisasInconsistentes) . snd) resultados
                then mostrarNucleo caso
                else return ()
        (_, RespuestaInconsistente) -> mostrarNucleo caso
        (_, RespuestaDemostracion PremisasInconsistentes) -> mostrarNucleo caso
        _ -> return ()

mostrarNucleo :: Caso -> IO ()
mostrarNucleo caso = do
    resultado <- nucleoInconsistente (contextoCaso caso) (premisasCaso caso)
    case resultado of
        Left mensaje -> putStrLn ("  │ No se pudo localizar el conflicto: " ++ mensaje)
        Right nucleo -> do
            putStrLn "  │ Premisas que ya bastan para producir la contradicción:"
            mapM_ (\(numero, formula) ->
                putStrLn ("  │   Premisa " ++ show numero ++ ": " ++ mostrarFormula formula)) nucleo

mostrarEvidenciaBusqueda :: Contexto -> [Formula] -> String -> Formula -> (String, EstadoLogico) -> IO ()
mostrarEvidenciaBusqueda contexto premisas variable formula (individuo, estado) =
    case estado of
        Deducida -> mostrarDemostracion contexto premisas
            (instanciarVariableBusqueda variable individuo formula)
        NegacionDeducida -> mostrarDemostracion contexto premisas
            (Negacion (instanciarVariableBusqueda variable individuo formula))
        Indeterminada -> mostrarModelos contexto premisas
            (instanciarVariableBusqueda variable individuo formula)
        _ -> return ()

mostrarDemostracion :: Contexto -> [Formula] -> Formula -> IO ()
mostrarDemostracion contexto premisas formula = do
    resultado <- demostrarFormula contexto premisas formula
    putStrLn ("  │ Prueba de: " ++ mostrarFormula formula)
    case resultado of
        Left mensaje -> putStrLn ("  │ " ++ mensaje)
        Right pasos -> do
            putStrLn "  │ Demostración formal encontrada:"
            mapM_ (putStrLn . ("  │   " ++)) pasos

mostrarModelos :: Contexto -> [Formula] -> Formula -> IO ()
mostrarModelos contexto premisas formula = do
    resultado <- modelosFormula contexto premisas formula
    case resultado of
        Left mensaje -> putStrLn ("  │ No se pudieron mostrar los modelos: " ++ mensaje)
        Right lineas -> do
            putStrLn "  │ Interpretaciones compatibles con las premisas:"
            mapM_ (putStrLn . ("  │   " ++)) lineas

mostrarRespuesta :: Respuesta -> IO ()
mostrarRespuesta (RespuestaDemostracion estado) =
    putStrLn ("  │ Estado: " ++ mostrarEstado estado)
mostrarRespuesta (RespuestaPosibilidad True) =
    putStrLn "  │ Estado: Sí, la situación es posible según las premisas."
mostrarRespuesta (RespuestaPosibilidad False) =
    putStrLn "  │ Estado: No, la situación no es posible según las premisas."
mostrarRespuesta RespuestaInconsistente =
    putStrLn "  │ Estado: No se puede evaluar: las premisas son inconsistentes."
mostrarRespuesta (RespuestaBusqueda resultados) =
    mapM_ mostrarPersona resultados
  where
    mostrarPersona (individuo, estado) =
        putStrLn ("  │ " ++ individuo ++ ": " ++ mostrarEstado estado)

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

casoGoodman :: Caso
casoGoodman = Caso
    "Nobles y cazadores (variante de Goodman)"
    (Contexto ["NA", "NB", "NC", "dijoCazadorA"] [] [] [])
    [ Equivalencia (Proposicion "NA")
        (Disyuncion
            (Conjuncion (Proposicion "dijoCazadorA") (Negacion (Proposicion "NA")))
            (Conjuncion (Negacion (Proposicion "dijoCazadorA")) (Proposicion "NA")))
    , Equivalencia (Proposicion "NB") (Proposicion "dijoCazadorA")
    , Equivalencia (Proposicion "NB") (Negacion (Proposicion "NC"))
    , Equivalencia (Proposicion "NC") (Proposicion "NA")
    ]
    [ Demostrar (Proposicion "NA")
    , Demostrar (Proposicion "NB")
    , Demostrar (Proposicion "NC")
    ]

casoHolmesWatson :: Caso
casoHolmesWatson = Caso
    "Holmes y Watson: el canguro y el zoológico"
    (Contexto [] ["holmes", "watson"] [("persona", ["holmes", "watson"])]
        [("vioCanguro", 1), ("visitoAustralia", 1), ("visitoZoo", 1)])
    [ Negacion (Predicado "visitoAustralia" [Individuo "holmes"])
    , Negacion (Predicado "visitoAustralia" [Individuo "watson"])
    , ParaTodo "x" "persona"
        (Implicacion
            (Predicado "vioCanguro" [Variable "x"])
            (Disyuncion
                (Predicado "visitoAustralia" [Variable "x"])
                (Predicado "visitoZoo" [Variable "x"])))
    , Negacion (Predicado "vioCanguro" [Individuo "watson"])
    , Predicado "vioCanguro" [Individuo "holmes"]
    ]
    [Demostrar (Predicado "visitoZoo" [Individuo "holmes"])]

casoRedSospechosos :: Caso
casoRedSospechosos = Caso
    "Red de sospechosos: un vínculo común"
    (Contexto [] ["ana", "bruno", "clara"]
        [("persona", ["ana", "bruno", "clara"])] [("vinculo", 2)])
    [ ParaTodo "x" "persona"
        (ParaTodo "y" "persona"
            (Implicacion
                (Predicado "vinculo" [Variable "x", Variable "y"])
                (Predicado "vinculo" [Variable "y", Variable "x"])))
    , Predicado "vinculo" [Individuo "ana", Individuo "bruno"]
    , Predicado "vinculo" [Individuo "ana", Individuo "clara"]
    ]
    [ Demostrar
        (Existe "u" "persona"
            (Conjuncion
                (Predicado "vinculo" [Individuo "bruno", Variable "u"])
                (Predicado "vinculo" [Individuo "clara", Variable "u"])))
    ]

casoOrdenCuantificadores :: Caso
casoOrdenCuantificadores = Caso
    "¿Cada sospechoso confía en la misma persona?"
    (Contexto [] ["ana", "bruno", "clara"]
        [("persona", ["ana", "bruno", "clara"])] [("confiaEn", 2)])
    [ParaTodo "x" "persona"
        (Existe "y" "persona" (Predicado "confiaEn" [Variable "x", Variable "y"]))]
    [Demostrar
        (Existe "y" "persona"
            (ParaTodo "x" "persona"
                (Predicado "confiaEn" [Variable "x", Variable "y"]))) ]

casoCraigSiete :: Caso
casoCraigSiete = Caso
    "Los siete sospechosos de Craig"
    (Contexto ["A", "B", "C", "D", "E", "F", "G"] [] [] [])
    [ Implicacion
        (Conjuncion (Negacion (Proposicion "E")) (Negacion (Proposicion "F")))
        (Disyuncion (Negacion (Proposicion "C")) (Negacion (Proposicion "D")))
    , Implicacion (Proposicion "B")
        (Conjuncion (Proposicion "A") (Proposicion "C"))
    , Implicacion (Proposicion "F")
        (Conjuncion (Proposicion "G") (Proposicion "E"))
    ]
    [Demostrar
        (Implicacion
            (Negacion (Conjuncion (Proposicion "E") (Proposicion "A")))
            (Negacion (Conjuncion (Proposicion "B") (Proposicion "D"))))]
