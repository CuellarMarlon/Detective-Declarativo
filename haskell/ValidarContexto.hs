module ValidarContexto (validarContexto) where

import Data.List (nub)
import Contexto

-- Devuelve una lista con los problemas encontrados en el contexto.
validarContexto :: Contexto -> [String]
validarContexto contexto =
    erroresDeNombres
    ++ erroresDeCategorias
    ++ erroresDePredicados
    ++ erroresDeDominio
  where
    nombres =
        proposiciones contexto
        ++ individuos contexto
        ++ map fst (categorias contexto)
        ++ map fst (predicados contexto)

    erroresDeNombres =
        [ "El nombre '" ++ nombre ++ "' esta repetido."
        | nombre <- repetidos nombres
        ]

    erroresDeCategorias =
        concatMap validarCategoria (categorias contexto)

    validarCategoria (nombreCategoria, miembros) =
        [ "En la categoria '" ++ nombreCategoria
            ++ "' se repite el individuo '" ++ miembro ++ "'."
        | miembro <- repetidos miembros
        ]
        ++
        [ "El individuo '" ++ miembro ++ "' de la categoria '"
            ++ nombreCategoria ++ "' no esta declarado."
        | miembro <- nub miembros
        , miembro `notElem` individuos contexto
        ]

    erroresDePredicados =
        [ "El predicado '" ++ nombrePredicado
            ++ "' debe tener al menos un argumento."
        | (nombrePredicado, cantidad) <- predicados contexto
        , cantidad < 1
        ]

    erroresDeDominio =
        [ "Un caso con categorias o predicados necesita al menos un individuo."
        | null (individuos contexto)
        , not (null (categorias contexto) && null (predicados contexto))
        ]

-- Devuelve cada elemento repetido una sola vez.
repetidos :: Eq a => [a] -> [a]
repetidos elementos =
    nub
        [ elemento
        | elemento <- elementos
        , length (filter (== elemento) elementos) > 1
        ]