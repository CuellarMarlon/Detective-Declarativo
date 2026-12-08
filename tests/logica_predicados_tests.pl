:- begin_tests(logica_predicados).
:- use_module('../prolog/logica_predicados').

dominio([persona-[ana, bruno]]).

test(universal_implica_instancia) :-
    dominio(D),
    analizar(D,
        [forall(x, persona, pred(culpable, [var(x)]))],
        pred(culpable, [ana]), Resultado),
    assertion(Resultado == se_deduce).

test(existencial_no_implica_individuo_concreto) :-
    dominio(D),
    analizar(D,
        [exists(x, persona, pred(culpable, [var(x)]))],
        pred(culpable, [ana]), Resultado),
    assertion(Resultado == indeterminada).

test(existencia_y_negacion_universal) :-
    dominio(D),
    analizar(D,
        [exists(x, persona, neg(pred(culpable, [var(x)])))],
        neg(forall(x, persona, pred(culpable, [var(x)]))), Resultado),
    assertion(Resultado == se_deduce).

test(relacion_de_dos_individuos) :-
    dominio(D),
    analizar(D,
        [pred(ayudo, [ana, bruno])],
        exists(x, persona, pred(ayudo, [var(x), bruno])), Resultado),
    assertion(Resultado == se_deduce).

test(contraejemplo_para_existencial) :-
    dominio(D),
    once(modelo(D, [], exists(x, persona, pred(culpable, [var(x)])), Modelo)),
    assertion(member(pred(culpable, [ana])-verdadero, Modelo)).

test(inconsistencia) :-
    dominio(D),
    analizar(D,
        [pred(culpable, [ana]), neg(pred(culpable, [ana]))],
        pred(culpable, [bruno]), Resultado),
    assertion(Resultado == inconsistente).

test(universal_en_conjunto_vacio) :-
    analizar([persona-[]], [], forall(x, persona, pred(culpable, [var(x)])), Resultado),
    assertion(Resultado == se_deduce).

test(existencial_en_conjunto_vacio) :-
    analizar([persona-[]], [], exists(x, persona, pred(culpable, [var(x)])), Resultado),
    assertion(Resultado == se_deduce_negacion).

test(variable_libre, [throws(error(existence_error(bound_variable, x), _))]) :-
    analizar([persona-[ana]], [], pred(culpable, [var(x)]), _).

test(categoria_no_declarada, [throws(error(existence_error(domain, persona), _))]) :-
    analizar([], [], forall(x, persona, pred(culpable, [var(x)])), _).

:- end_tests(logica_predicados).
