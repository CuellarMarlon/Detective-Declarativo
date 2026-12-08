:- begin_tests(demostrador_proposicional).
:- use_module('../prolog/demostrador_proposicional').

test(modus_ponens) :-
    demostrar([prop(a), implica(prop(a), prop(b))], prop(b), Prueba),
    assertion(Prueba = aplicacion(ri1, prop(b), _)).

test(modus_tollens) :-
    demostrar([implica(prop(a), prop(b)), neg(prop(b))], neg(prop(a)), Prueba),
    assertion(Prueba = aplicacion(ri7, neg(prop(a)), _)).

test(introduccion_conjuncion) :-
    demostrar([prop(a), prop(b)], conj(prop(a), prop(b)), Prueba),
    assertion(Prueba = aplicacion(ri3, conj(prop(a), prop(b)), _)).

test(eliminacion_conjuncion) :-
    demostrar([conj(prop(a), prop(b))], prop(a), Prueba),
    assertion(Prueba = aplicacion(ri4a, prop(a), _)).

test(introduccion_implicacion) :-
    demostrar([], implica(prop(a), prop(a)), Prueba),
    assertion(Prueba = subprueba(ri2, supone(prop(a)), _, implica(prop(a), prop(a)))).

test(introduccion_disyuncion) :-
    demostrar([prop(a)], disy(prop(a), prop(b)), Prueba),
    assertion(Prueba = aplicacion(ri5_izquierda, disy(prop(a), prop(b)), _)).

test(silogismo_disyuntivo) :-
    demostrar([disy(prop(a), prop(b)), neg(prop(a))], prop(b), Prueba),
    assertion(Prueba = aplicacion(silogismo_disyuntivo, prop(b), _)).

test(doble_negacion) :-
    demostrar([neg(neg(prop(a)))], prop(a), Prueba),
    assertion(Prueba = ley_l17_doble_negacion(_)).

test(formula_no_demostrada, [fail]) :-
    demostrar([implica(prop(a), prop(b))], prop(b), _).

:- end_tests(demostrador_proposicional).
