:- begin_tests(prototipo).

:- consult('../prolog/caso_prototipo.pl').

test(personas_con_oportunidad) :-
    findall(Persona, tuvo_oportunidad(Persona), Personas),
    assertion(Personas == [ana]).

test(contradiccion_en_la_salida) :-
    findall(Persona-Declarada-Registrada,
            contradiccion_salida(Persona, Declarada, Registrada),
            Contradicciones),
    assertion(Contradicciones == [clara-2000-2100]).

test(explicacion_incluye_datos_del_caso) :-
    with_output_to(string(Texto), explicar_oportunidades),
    assertion(sub_string(Texto, _, _, _, "ana tenia acceso")),
    assertion(sub_string(Texto, _, _, _, "2020 a 2035")),
    assertion(sub_string(Texto, _, _, _, "2000 a 2050")).

:- end_tests(prototipo).
