module Ejemplos where

import Caso
import Contexto
import Data.Char (isSpace)
import Data.List (intercalate)
import Formula
import Objetivo

limpiar :: String -> String
limpiar = reverse . dropWhile isSpace . reverse . dropWhile isSpace

separar :: Char -> String -> [String]
separar _ [] = []
separar delimitador texto =
    let (parte, resto) = break (== delimitador) texto
    in parte : case resto of
        [] -> []
        _ : restantes -> separar delimitador restantes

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

mostrarFormula :: Formula -> String
mostrarFormula expresion = case expresion of
    Proposicion nombre -> nombre
    Predicado nombre terminos -> nombre ++ "(" ++ intercalate ", " (map mostrarTermino terminos) ++ ")"
    Negacion formula -> "no " ++ atomica formula
    Conjuncion izquierda derecha -> binaria "y" izquierda derecha
    Disyuncion izquierda derecha -> binaria "o" izquierda derecha
    Implicacion izquierda derecha -> binaria "implica" izquierda derecha
    Equivalencia izquierda derecha -> binaria "si_y_solo_si" izquierda derecha
    ParaTodo variable conjunto formula -> "para todo " ++ variable ++ " en " ++ conjunto ++ ": " ++ mostrarFormula formula
    Existe variable conjunto formula -> "existe " ++ variable ++ " en " ++ conjunto ++ ": " ++ mostrarFormula formula
  where
    binaria operador izquierda derecha = atomica izquierda ++ " " ++ operador ++ " " ++ atomica derecha
    atomica formula = case formula of
        Proposicion _ -> mostrarFormula formula
        Predicado _ _ -> mostrarFormula formula
        Negacion _ -> mostrarFormula formula
        _ -> "(" ++ mostrarFormula formula ++ ")"
    mostrarTermino (Individuo nombre) = nombre
    mostrarTermino (Variable nombre) = nombre

casoProposicional :: Caso
casoProposicional = Caso "Sospechosos A y B" (Contexto ["A", "B"] [] [] [])
    [Implicacion (Proposicion "B") (Proposicion "A"), Negacion (Proposicion "A")]
    [Demostrar (Negacion (Proposicion "B")), Posibilidad (Proposicion "B")]

casoPredicados :: Caso
casoPredicados = Caso "Personas culpables"
    (Contexto [] ["ana", "bruno"] [("persona", ["ana", "bruno"])] [("culpable", 1), ("sospechoso", 1)])
    [ParaTodo "x" "persona" (Implicacion (Predicado "culpable" [Variable "x"]) (Predicado "sospechoso" [Variable "x"])),
     Predicado "culpable" [Individuo "ana"]]
    [Demostrar (Predicado "sospechoso" [Individuo "ana"]), Buscar "y" "persona" (Predicado "culpable" [Variable "y"])]

casoGoodman :: Caso
casoGoodman = Caso "Nobles y cazadores (variante de Goodman)"
    (Contexto ["NA", "NB", "NC", "dijoCazadorA"] [] [] [])
    [Equivalencia (Proposicion "NA") (Disyuncion
        (Conjuncion (Proposicion "dijoCazadorA") (Negacion (Proposicion "NA")))
        (Conjuncion (Negacion (Proposicion "dijoCazadorA")) (Proposicion "NA"))),
     Equivalencia (Proposicion "NB") (Proposicion "dijoCazadorA"),
     Equivalencia (Proposicion "NB") (Negacion (Proposicion "NC")),
     Equivalencia (Proposicion "NC") (Proposicion "NA")]
    (map (Demostrar . Proposicion) ["NA", "NB", "NC"])

casoHolmesWatson :: Caso
casoHolmesWatson = Caso "Holmes y Watson: el canguro y el zoológico"
    (Contexto [] ["holmes", "watson"] [("persona", ["holmes", "watson"])]
        [("vioCanguro", 1), ("visitoAustralia", 1), ("visitoZoo", 1)])
    [Negacion (Predicado "visitoAustralia" [Individuo "holmes"]),
     Negacion (Predicado "visitoAustralia" [Individuo "watson"]),
     ParaTodo "x" "persona" (Implicacion (Predicado "vioCanguro" [Variable "x"])
        (Disyuncion (Predicado "visitoAustralia" [Variable "x"]) (Predicado "visitoZoo" [Variable "x"]))),
     Negacion (Predicado "vioCanguro" [Individuo "watson"]), Predicado "vioCanguro" [Individuo "holmes"]]
    [Demostrar (Predicado "visitoZoo" [Individuo "holmes"])]

casoRedSospechosos :: Caso
casoRedSospechosos = Caso "Red de sospechosos: un vínculo común"
    (Contexto [] ["ana", "bruno", "clara"] [("persona", ["ana", "bruno", "clara"])] [("vinculo", 2)])
    [ParaTodo "x" "persona" (ParaTodo "y" "persona" (Implicacion
        (Predicado "vinculo" [Variable "x", Variable "y"]) (Predicado "vinculo" [Variable "y", Variable "x"]))),
     Predicado "vinculo" [Individuo "ana", Individuo "bruno"],
     Predicado "vinculo" [Individuo "ana", Individuo "clara"]]
    [Demostrar (Existe "u" "persona" (Conjuncion
        (Predicado "vinculo" [Individuo "bruno", Variable "u"]) (Predicado "vinculo" [Individuo "clara", Variable "u"])))]

casoOrdenCuantificadores :: Caso
casoOrdenCuantificadores = Caso "¿Cada sospechoso confía en la misma persona?"
    (Contexto [] ["ana", "bruno", "clara"] [("persona", ["ana", "bruno", "clara"])] [("confiaEn", 2)])
    [ParaTodo "x" "persona" (Existe "y" "persona" (Predicado "confiaEn" [Variable "x", Variable "y"]))]
    [Demostrar (Existe "y" "persona" (ParaTodo "x" "persona" (Predicado "confiaEn" [Variable "x", Variable "y"])))]

casoCraigSiete :: Caso
casoCraigSiete = Caso "Los siete sospechosos de Craig" (Contexto ["A", "B", "C", "D", "E", "F", "G"] [] [] [])
    [Implicacion (Conjuncion (Negacion (Proposicion "E")) (Negacion (Proposicion "F")))
        (Disyuncion (Negacion (Proposicion "C")) (Negacion (Proposicion "D"))),
     Implicacion (Proposicion "B") (Conjuncion (Proposicion "A") (Proposicion "C")),
     Implicacion (Proposicion "F") (Conjuncion (Proposicion "G") (Proposicion "E"))]
    [Demostrar (Implicacion (Negacion (Conjuncion (Proposicion "E") (Proposicion "A")))
        (Negacion (Conjuncion (Proposicion "B") (Proposicion "D"))))]
