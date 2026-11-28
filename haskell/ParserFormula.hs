module ParserFormula (leerFormula) where

import Data.Char (isAlpha, isAlphaNum)
import Text.ParserCombinators.ReadP

import Formula

-- Palabras que forman parte de lenguaje.
palabrasReservadas :: [String]
palabrasReservadas = ["no", "y", "o", "implica", "si_y_solo_si", "para", "todo", "existe", "en"]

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
formulaBasica = entreParentesis +++ predicado +++ proposicion

entreParentesis :: ReadP Formula
entreParentesis = do
    conEspacios (char '(')
    contenido <- formula
    conEspacios (char ')')
    return contenido

-- Lee un individuo que aparece como argumento de un predicado.
termino :: ReadP Termino
termino = do
    identificador <- conEspacios nombre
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

-- Lee toda la entrada y devuelve la formula o un mensaje de error.
leerFormula :: String -> Either String Formula
leerFormula entrada =
    case readP_to_S (skipSpaces *> formula <* skipSpaces <* eof) entrada of
        [] -> Left "No se pudo leer la formula."
        resultados -> Right (fst (last resultados))
