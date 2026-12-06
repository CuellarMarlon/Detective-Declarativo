import Contexto
import Formula
import Objetivo
import System.Exit (exitFailure)

main :: IO ()
main = do
    let contexto = Contexto [] ["ana", "bruno"]
            [("persona", ["ana", "bruno"])] [("culpable", 1), ("ayudo", 2)]
        objetivo = Buscar "x" "persona" (Predicado "culpable" [Variable "x"])
        pruebas =
            [ ("leer busqueda", leerObjetivo "buscar x en persona: culpable(x)" == Right objetivo)
            , ("aceptar Buscar", leerObjetivo "Buscar x en persona: culpable(x)" == Right objetivo)
            , ("validar busqueda", null (validarObjetivo contexto objetivo))
            , ("rechazar cabecera incompleta", esError (leerObjetivo "buscar x persona: culpable(x)"))
            , ("rechazar formula incompleta", esError (leerObjetivo "buscar x en persona: culpable("))
            , ("rechazar categoria desconocida", invalido contexto "buscar x en testigo: culpable(x)")
            , ("rechazar variable sin declarar", invalido contexto "buscar x en persona: ayudo(x, z)")
            , ("rechazar cantidad incorrecta", invalido contexto "buscar x en persona: ayudo(x)")
            , ("rechazar colision de variable", invalido contexto "buscar ana en persona: culpable(ana)")
            , ("permitir variable cuantificada", valido contexto "buscar x en persona: existe z en persona: ayudo(x, z)")
            , ("comprobar contexto", not (null (validarObjetivo (Contexto [] ["ana"] [("persona", ["bruno"])] [("culpable", 1)]) objetivo)))
            , ("leer demostracion", leerObjetivo "demostrar: culpable(ana)" == Right (Demostrar (Predicado "culpable" [Individuo "ana"])))
            , ("leer posibilidad", leerObjetivo "Posibilidad: no culpable(ana)" == Right (Posibilidad (Negacion (Predicado "culpable" [Individuo "ana"]))))
            , ("validar demostracion", valido contexto "demostrar: culpable(ana)")
            , ("validar posibilidad", valido contexto "posibilidad: culpable(bruno)")
            , ("rechazar individuo desconocido en demostracion", invalido contexto "demostrar: culpable(clara)")
            , ("rechazar variable libre en posibilidad", invalido contexto "posibilidad: culpable(x)")
            , ("rechazar formula vacia", esError (leerObjetivo "demostrar:"))
            , ("rechazar objetivo desconocido", esError (leerObjetivo "verificar: culpable(ana)"))
            ]
    mapM_ mostrar pruebas
    if all snd pruebas then return () else exitFailure

esError :: Either a b -> Bool
esError (Left _) = True
esError (Right _) = False

valido :: Contexto -> String -> Bool
valido contexto entrada = case leerObjetivo entrada of
    Left _ -> False
    Right objetivo -> null (validarObjetivo contexto objetivo)

invalido :: Contexto -> String -> Bool
invalido contexto entrada = case leerObjetivo entrada of
    Left _ -> False
    Right objetivo -> not (null (validarObjetivo contexto objetivo))

mostrar :: (String, Bool) -> IO ()
mostrar (nombre, exito) = putStrLn ((if exito then "OK: " else "ERROR: ") ++ nombre)
