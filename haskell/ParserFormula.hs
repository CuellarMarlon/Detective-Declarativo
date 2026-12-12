module ParserFormula (leerFormula, leerFormulaConVariables, leerBusqueda) where

import Data.Char (isAlpha, isAlphaNum)
import Text.ParserCombinators.ReadP

import Formula

-- Palabras que forman parte de lenguaje.
palabrasReservadas :: [String]
palabrasReservadas = ["no", "y", "o", "implica", "si_y_solo_si", "para", "todo", "existe", "en", "buscar", "Buscar", "demostrar", "Demostrar", "posibilidad", "Posibilidad"]

-- Caracteres que pueden aparecer despues de la primera letra.
esParteNombre :: Char -> Bool
esParteNombre caracter = isAlphaNum caracter || caracter == '_'

-- Leer un nombre como A, culpable o perosna_1.
nombre :: ReadP String
nombre = do
    primera <- satisfy isAlpha
    resto <- munch esParteNombre

    let resultado = primera : resto

    if resultado `elem` palabrasReservadas
        then pfail
        else return resultado

-- Lee una palabra reservada completa.
palabra :: String -> ReadP String 
palabra texto = do
    resultado <- string texto
    siguiente <- look

    case siguiente of
        caracter : _ | esParteNombre caracter -> pfail
        _ -> return resultado

-- En una posición de variable o término, "y" no es un conector.
nombreVariable :: ReadP String
nombreVariable = nombre +++ palabra "y"

-- Lee algo y despues descarta los espacios que lo siguen.
conEspacios :: ReadP a -> ReadP a
conEspacios lector = lector <* skipSpaces

-- Lee una palabra reservada y los espacios que la siguen.
operador :: String -> ReadP String
operador texto = conEspacios (palabra texto)

-- La formula completa comienza por el nivel de menor prioridad.
formula :: ReadP Formula
formula = equivalencia

equivalencia :: ReadP Formula
equivalencia =
    chainl1 implicacion (Equivalencia <$ operador "si_y_solo_si")

implicacion :: ReadP Formula
implicacion =
    chainr1 disyuncion (Implicacion <$ operador "implica")

disyuncion :: ReadP Formula
disyuncion =
    chainl1 conjuncion (Disyuncion <$ operador "o")

conjuncion :: ReadP Formula
conjuncion =
    chainl1 negacion (Conjuncion <$ operador "y")

negacion :: ReadP Formula
negacion = negacionExplicita +++ formulaBasica

negacionExplicita :: ReadP Formula
negacionExplicita = do
    operador "no"
    contenido <- negacion
    return (Negacion contenido)

formulaBasica :: ReadP Formula
formulaBasica = entreParentesis +++ cuantificador +++ predicado +++ proposicion

-- Lee un cuantificador universal o existencial.
cuantificador :: ReadP Formula
cuantificador = universal +++ existencial

universal :: ReadP Formula
universal = do
    operador "para"
    operador "todo"
    variable <- conEspacios nombreVariable
    operador "en"
    categoria <- conEspacios nombre
    conEspacios (char ':')

    contenido <- formula
    finDelCuerpo

    return (ParaTodo variable categoria contenido)

existencial :: ReadP Formula
existencial = do
    operador "existe"
    variable <- conEspacios nombreVariable
    operador "en"
    categoria <- conEspacios nombre
    conEspacios (char ':')

    contenido <- formula
    finDelCuerpo

    return (Existe variable categoria contenido)

-- El cuerpo llega hasta el final de la formula que lo contiene.
finDelCuerpo :: ReadP ()
finDelCuerpo = do
    restante <- look
    case restante of
        []      -> return ()
        ')' : _ -> return ()
        _       -> pfail

entreParentesis :: ReadP Formula
entreParentesis = do
    conEspacios (char '(')
    contenido <- formula
    conEspacios (char ')')
    return contenido

-- Lee un individuo que aparece como argumento de un predicado.
termino :: ReadP Termino
termino = do
    identificador <- conEspacios nombreVariable
    return (Individuo identificador)

-- Lee expresiones como culpable(ana) o ayudo(ana, bruno).
predicado :: ReadP Formula
predicado = do
    identificador <- conEspacios nombre
    conEspacios (char '(')
    argumentos <- sepBy1 termino (conEspacios (char ','))
    conEspacios (char ')')
    return (Predicado identificador argumentos)

proposicion :: ReadP Formula
proposicion = do
    identificador <- conEspacios nombre
    return (Proposicion identificador)

-- Recorre la formula y convierte en Variable los nombres cuantificados.
identificarVariables :: [String] -> Formula -> Formula
identificarVariables variables expresion =
    case expresion of
        Proposicion nombreProposicion -> 
            Proposicion nombreProposicion

        Predicado nombrePredicado argumentos ->
            Predicado nombrePredicado
                (map (identificarTermino variables) argumentos)

        Negacion contenido ->
            Negacion (identificarVariables variables contenido)

        Conjuncion izquierda derecha ->
            Conjuncion
                (identificarVariables variables izquierda)
                (identificarVariables variables derecha)

        Disyuncion izquierda derecha ->
            Disyuncion
                (identificarVariables variables izquierda)
                (identificarVariables variables derecha)

        Implicacion izquierda derecha ->
            Implicacion
                (identificarVariables variables izquierda)
                (identificarVariables variables derecha)

        Equivalencia izquierda derecha ->
            Equivalencia
                (identificarVariables variables izquierda)
                (identificarVariables variables derecha)

        ParaTodo variable categoria contenido ->
            ParaTodo variable categoria
                (identificarVariables (variable : variables) contenido)

        Existe variable categoria contenido ->
            Existe variable categoria
                (identificarVariables (variable : variables) contenido)

identificarTermino :: [String] -> Termino -> Termino
identificarTermino variables terminoLeido =
    case terminoLeido of
        Individuo nombreTermino
            | nombreTermino `elem` variables -> Variable nombreTermino
            | otherwise -> Individuo nombreTermino

        Variable nombreTermino ->
            Variable nombreTermino

-- Lee toda la entrada y devuelve la formula o un mensaje de error.
leerFormula :: String -> Either String Formula
leerFormula = leerFormulaConVariables []

-- En una busqueda, los nombres indicados son variables libres.
leerFormulaConVariables :: [String] -> String -> Either String Formula
leerFormulaConVariables variables entrada =
    case readP_to_S (skipSpaces *> formula <* skipSpaces <* eof) entrada of
        [] -> Left "No se pudo leer la formula."
        resultados -> Right (identificarVariables variables (fst (last resultados)))

-- Lee la cabecera de una busqueda y luego su formula con la variable activa.
leerBusqueda :: String -> Either String (String, String, Formula)
leerBusqueda entrada =
    case readP_to_S (skipSpaces *> cabeceraBusqueda) entrada of
        [] -> Left "Se esperaba: buscar variable en categoria: formula."
        resultados ->
            let ((variable, categoria), textoFormula) = last resultados
            in case leerFormulaConVariables [variable] textoFormula of
                Left errorFormula -> Left errorFormula
                Right contenido -> Right (variable, categoria, contenido)
  where
    cabeceraBusqueda = do
        conEspacios (palabra "buscar" +++ palabra "Buscar")
        variable <- conEspacios nombreVariable
        operador "en"
        categoria <- conEspacios nombre
        conEspacios (char ':')
        return (variable, categoria)
