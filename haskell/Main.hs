import Caso
import Contexto
import Formula
import Objetivo
import PrologBridge
import System.IO (hFlush, isEOF, stdout)

main :: IO ()
main = do
    putStrLn "╔══════════════════════════════════════╗"
    putStrLn "║       DETECTIVE DECLARATIVO          ║"
    putStrLn "║  Problemas de lógica en Haskell y Prolog ║"
    putStrLn "╚══════════════════════════════════════╝"
    menu

menu :: IO ()
menu = do
    putStrLn "\nElige un caso de ejemplo:"
    putStrLn "  1. Sospechosos A y B (lógica proposicional)"
    putStrLn "  2. Personas culpables (lógica de predicados)"
    putStrLn "  0. Salir"
    opcion <- leerOpcion "Opción: "
    case opcion of
        Nothing -> despedida
        Just "1" -> ejecutarCaso casoProposicional >> menu
        Just "2" -> ejecutarCaso casoPredicados >> menu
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
        Right respuesta -> mostrarRespuesta respuesta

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
