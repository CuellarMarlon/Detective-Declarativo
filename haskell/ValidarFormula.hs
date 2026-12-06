module ValidarFormula (validarFormula, validarFormulaConVariables) where

import Contexto
import Formula

-- Comprueba una formula usando las declaraciones de un caso.
validarFormula :: Contexto -> Formula -> [String]
validarFormula contexto = validarFormulaConVariables contexto []

-- Permite las variables libres declaradas para una busqueda.
validarFormulaConVariables :: Contexto -> [String] -> Formula -> [String]
validarFormulaConVariables contexto variablesIniciales = revisar variablesIniciales
  where
    -- La lista guarda las variables cuantificadas que estan activas.
    revisar :: [String] -> Formula -> [String]
    revisar variables expresion =
        case expresion of
            Proposicion nombre ->
                validarProposicion nombre

            Predicado nombre argumentos ->
                validarPredicado variables nombre argumentos

            Negacion contenido ->
                revisar variables contenido

            Conjuncion izquierda derecha ->
                revisarAmbas variables izquierda derecha

            Disyuncion izquierda derecha ->
                revisarAmbas variables izquierda derecha

            Implicacion izquierda derecha ->
                revisarAmbas variables izquierda derecha

            Equivalencia izquierda derecha ->
                revisarAmbas variables izquierda derecha

            ParaTodo variable categoria contenido ->
                validarCuantificador variables variable categoria contenido

            Existe variable categoria contenido ->
                validarCuantificador variables variable categoria contenido

    revisarAmbas variables izquierda derecha =
        revisar variables izquierda ++ revisar variables derecha

    validarProposicion nombre
        | nombre `elem` proposiciones contexto = []
        | otherwise =
            ["La proposicion '" ++ nombre ++ "' no esta declarada."]

    validarPredicado variables nombre argumentos =
        erroresDelPredicado nombre argumentos
        ++ concatMap (validarTermino variables) argumentos

    erroresDelPredicado nombre argumentos =
        case lookup nombre (predicados contexto) of
            Nothing ->
                ["El predicado '" ++ nombre ++ "' no esta declarado."]

            Just cantidadEsperada
                | length argumentos == cantidadEsperada -> []
                | otherwise ->
                    [ "El predicado '" ++ nombre ++ "' espera "
                        ++ show cantidadEsperada ++ " argumento(s), pero recibio "
                        ++ show (length argumentos) ++ "."
                    ]

    validarTermino variables termino =
        case termino of
            Individuo nombre
                | nombre `elem` individuos contexto -> []
                | otherwise ->
                    ["El individuo '" ++ nombre ++ "' no esta declarado."]

            Variable nombre
                | nombre `elem` variables -> []
                | otherwise ->
                    ["La variable '" ++ nombre ++ "' no esta ligada."]

    validarCuantificador variables variable categoria contenido =
        erroresCategoria ++ revisar (variable : variables) contenido
      where
        erroresCategoria
            | categoria `elem` map fst (categorias contexto) = []
            | otherwise =
                ["La categoria '" ++ categoria ++ "' no esta declarada."]
