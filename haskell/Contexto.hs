module Contexto where

-- Declaraciones que el usuario proporciona para un caso.
data Contexto = Contexto
    { proposiciones :: [String]
    , individuos    :: [String]
    , categorias    :: [(String, [String])]
    , predicados    :: [(String, Int)]
    }
    deriving (Eq, Show)