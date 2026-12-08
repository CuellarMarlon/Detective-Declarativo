:- begin_tests(logica_proposicional).
:- use_module('../prolog/logica_proposicional').

test(modus_tollens) :-
    analizar([implica(prop(b), prop(a)), neg(prop(a))], neg(prop(b)), Resultado),
    assertion(Resultado == se_deduce).

test(negacion_de_conclusion) :-
    analizar([implica(prop(b), prop(a)), neg(prop(a))], prop(b), Resultado),
    assertion(Resultado == se_deduce_negacion).

test(indeterminado_y_contraejemplo) :-
    analizar([implica(prop(b), prop(a))], neg(prop(b)), Resultado),
    assertion(Resultado == indeterminada),
    once(modelo([implica(prop(b), prop(a))], neg(neg(prop(b))), Modelo)),
    assertion(Modelo == [a-verdadero, b-verdadero]).

test(inconsistencia_no_demuestra_todo) :-
    analizar([prop(a), neg(prop(a))], prop(b), Resultado),
    assertion(Resultado == inconsistente).

test(tautologia_sin_premisas) :-
    analizar([], disy(prop(a), neg(prop(a))), Resultado),
    assertion(Resultado == se_deduce).

test(equivalencia_y_conjuncion) :-
    analizar([equiv(prop(a), prop(b)), prop(a)], conj(prop(a), prop(b)), Resultado),
    assertion(Resultado == se_deduce).

test(variacion_goodman_nobles_y_cazadores) :-
    Premisas =
        [ equiv(prop(na),
            disy(conj(prop(s), neg(prop(na))),
                 conj(neg(prop(s)), prop(na))))
        , equiv(prop(nb), prop(s))
        , equiv(prop(nb), neg(prop(nc)))
        , equiv(prop(nc), prop(na))
        ],
    Meta = conj(prop(na), conj(neg(prop(nb)), prop(nc))),
    analizar(Premisas, Meta, Resultado),
    assertion(Resultado == se_deduce).

test(posibilidad_imposible, [fail]) :-
    modelo([prop(a)], neg(prop(a)), _).

test(formula_desconocida, [throws(error(domain_error(formula_proposicional, _), _))]) :-
    analizar([], desconocida, _).

:- end_tests(logica_proposicional).
