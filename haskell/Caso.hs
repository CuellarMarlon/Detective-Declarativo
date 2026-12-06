module Caso (Caso(..), leerCaso, validarCaso) where

import Contexto
import Data.Char (isSpace)
import Data.Either (partitionEithers)
import Formula
import Objetivo
import ParserFormula (leerFormula)
import ValidarContexto (validarContexto)
import ValidarFormula (validarFormula)

-- Un caso ya leido, con sus formulas y objetivos estructurados.
data Caso = Caso
    { tituloCaso :: String
    , contextoCaso :: Contexto
    , premisasCaso :: [Formula]
    , objetivosCaso :: [Objetivo]
    }
    deriving (Eq, Show)

-- Lee los textos y devuelve todos los errores encontrados, con su ubicacion.
leerCaso :: String -> Contexto -> [String] -> [String] -> Either [String] Caso
leerCaso titulo contexto textosPremisas textosObjetivos =
    if null errores
        then Right (Caso titulo contexto premisas objetivos)
        else Left errores
  where
    (erroresPremisas, premisas) = leerElementos "Premisa" leerFormula (validarFormula contexto) textosPremisas
    (erroresObjetivos, objetivos) = leerElementos "Objetivo" leerObjetivo (validarContenidoObjetivo contexto) textosObjetivos
    errores = erroresPremisas ++ erroresObjetivos
        ++ validarDatosGenerales titulo contexto
        ++ ["El caso debe tener al menos un objetivo." | null textosObjetivos]

-- Tambien permite validar un caso construido directamente en codigo.
validarCaso :: Caso -> [String]
validarCaso caso =
    validarContenido (tituloCaso caso) (contextoCaso caso)
        (premisasCaso caso) (objetivosCaso caso)
    ++ ["El caso debe tener al menos un objetivo." | null (objetivosCaso caso)]

leerElementos :: String -> (String -> Either String a) -> (a -> [String]) -> [String] -> ([String], [a])
leerElementos nombre lector validar textos =
    let (errores, valores) = partitionEithers
            [ case lector texto of
                Left errorLectura -> Left [etiqueta nombre numero ++ errorLectura]
                Right valor -> case validar valor of
                    [] -> Right valor
                    problemas -> Left (map (etiqueta nombre numero ++) problemas)
            | (numero, texto) <- zip [1 :: Int ..] textos
            ]
    in (concat errores, valores)

validarContenido :: String -> Contexto -> [Formula] -> [Objetivo] -> [String]
validarContenido titulo contexto premisas objetivos =
    validarDatosGenerales titulo contexto
    ++ concat
        [ map (etiqueta "Premisa" numero ++) (validarFormula contexto premisa)
        | (numero, premisa) <- zip [1 :: Int ..] premisas
        ]
    ++ concat
        [ map (etiqueta "Objetivo" numero ++) (validarContenidoObjetivo contexto objetivo)
        | (numero, objetivo) <- zip [1 :: Int ..] objetivos
        ]

etiqueta :: String -> Int -> String
etiqueta nombre numero = nombre ++ " " ++ show numero ++ ": "

validarDatosGenerales :: String -> Contexto -> [String]
validarDatosGenerales titulo contexto =
    ["El titulo no puede estar vacio." | all isSpace titulo]
    ++ map ("Contexto: " ++) (validarContexto contexto)
