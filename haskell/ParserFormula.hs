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

-- Por ahora una formula puede ser una negacion o una proposicion.
formula :: ReadP Formula
formula = negacion +++ proposicion

negacion :: ReadP Formula
negacion = do
    palabra "no"
    skipSpaces
    contenido <- formula
    return (Negacion contenido)

proposicion :: ReadP Formula
proposicion = do
    identificador <- nombre
    return (Proposicion identificador)

-- Intenta leer toda la entrada y devuelve el resultado o un error.
leerFormula :: String -> Either String Formula
leerFormula entrada =
    case readP_to_S (skipSpaces *> formula <* skipSpaces <* eof) entrada of
        [] -> Left "Error: No se pudo parsear la formula."
        resultados -> Right (fst (last resultados))