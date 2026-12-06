module Objetivo (Objetivo(..), leerObjetivo, validarObjetivo) where

import Contexto
import Data.Char (isSpace)
import Data.List (stripPrefix)
import Formula
import ParserFormula (leerBusqueda, leerFormula)
import ValidarContexto (validarContexto)
import ValidarFormula (validarFormula, validarFormulaConVariables)

-- Una busqueda evalua la formula para cada individuo de una categoria.
data Objetivo
    = Buscar String String Formula
    | Demostrar Formula
    | Posibilidad Formula
    deriving (Eq, Show)

leerObjetivo :: String -> Either String Objetivo
leerObjetivo entrada =
    case cabeceraSimple (dropWhile isSpace entrada) of
        Just (constructor, texto) -> constructor <$> leerFormula texto
        Nothing -> do
            (variable, categoria, formula) <- leerBusqueda entrada
            return (Buscar variable categoria formula)
  where
    cabeceraSimple texto = buscarPrefijo
        [("demostrar", Demostrar), ("Demostrar", Demostrar),
         ("posibilidad", Posibilidad), ("Posibilidad", Posibilidad)] texto

    buscarPrefijo [] _ = Nothing
    buscarPrefijo ((nombre, constructor) : resto) texto =
        case stripPrefix nombre texto of
            Just siguiente -> case dropWhile isSpace siguiente of
                ':' : contenido -> Just (constructor, contenido)
                _ -> buscarPrefijo resto texto
            Nothing -> buscarPrefijo resto texto

validarObjetivo :: Contexto -> Objetivo -> [String]
validarObjetivo contexto (Demostrar formula) =
    validarContexto contexto ++ validarFormula contexto formula
validarObjetivo contexto (Posibilidad formula) =
    validarContexto contexto ++ validarFormula contexto formula
validarObjetivo contexto (Buscar variable categoria formula) =
    validarContexto contexto
    ++ erroresCategoria
    ++ erroresVariable
    ++ validarFormulaConVariables contexto [variable] formula
  where
    erroresCategoria
        | categoria `elem` map fst (categorias contexto) = []
        | otherwise = ["La categoria '" ++ categoria ++ "' no esta declarada."]

    -- Evita que un nombre represente a la vez un individuo y la variable buscada.
    nombresDeclarados = proposiciones contexto ++ individuos contexto
        ++ map fst (categorias contexto) ++ map fst (predicados contexto)
    erroresVariable
        | variable `elem` nombresDeclarados =
            ["La variable '" ++ variable ++ "' coincide con un nombre declarado."]
        | otherwise = []
