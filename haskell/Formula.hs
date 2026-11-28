module Formula where

data Termino
    = Individuo String
    | Variable String
    deriving (Eq, Show)

data Formula 
    = Proposicion String
    | Predicado String [Termino]
    | Negacion Formula
    | Conjuncion Formula Formula
    | Disyuncion Formula Formula
    | Implicacion Formula Formula
    | Equivalencia Formula Formula
    | ParaTodo String String Formula
    | Existe String String Formula
    deriving (Eq, Show)