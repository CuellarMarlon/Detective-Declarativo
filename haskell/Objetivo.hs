module Objetivo (Objetivo(..), leerObjetivo, validarObjetivo) where

import Contexto
import Formula
import ParserFormula (leerBusqueda)
import ValidarContexto (validarContexto)
import ValidarFormula (validarFormulaConVariables)

-- Una busqueda evalua la formula para cada individuo de una categoria.
data Objetivo = Buscar String String Formula
    deriving (Eq, Show)

leerObjetivo :: String -> Either String Objetivo
leerObjetivo entrada = do
    (variable, categoria, formula) <- leerBusqueda entrada
    return (Buscar variable categoria formula)

validarObjetivo :: Contexto -> Objetivo -> [String]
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
