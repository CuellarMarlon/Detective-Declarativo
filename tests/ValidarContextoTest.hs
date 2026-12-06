import Contexto
import ValidarContexto

main :: IO ()
main = do
    let casoBueno =
            Contexto
                ["A"]
                ["ana", "bruno"]
                [("persona", ["ana", "bruno"])]
                [("culpable", 1)]

    let casoMalo =
            Contexto
                []
                ["ana"]
                [("persona", ["ana", "bruno"])]
                [("culpable", 1)]

    if null (validarContexto casoBueno)
        && not (null (validarContexto casoMalo))
        then putStrLn "OK: validacion basica del contexto"
        else error "Fallo la validacion basica del contexto"