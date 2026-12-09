:- begin_tests(demostrador_proposicional).
:- use_module('../prolog/demostrador_proposicional').
:- use_module('../prolog/verificador_proposicional').

test(modus_ponens) :-
    demostrar([prop(a), implica(prop(a), prop(b))], prop(b), Prueba),
    assertion(Prueba = aplicacion(ri1, prop(b), _)).

test(verificar_prueba_modus_ponens) :-
    verificar_proposicional([prop(a), implica(prop(a), prop(b))], prop(b),
        aplicacion(ri1, prop(b),
            [premisa(1, prop(a)), premisa(2, implica(prop(a), prop(b)))] )).

test(rechazar_prueba_con_referencia_falsa, [fail]) :-
    verificar_proposicional([prop(a), implica(prop(a), prop(b))], prop(b),
        aplicacion(ri1, prop(b),
            [premisa(1, prop(a)), premisa(2, implica(prop(b), prop(a)))] )).

test(verificar_prueba_condicional) :-
    demostrar([], implica(prop(a), prop(a)), Prueba),
    verificar_proposicional([], implica(prop(a), prop(a)), Prueba).

test(verificar_reduccion_al_absurdo) :-
    Premisas = [implica(neg(prop(a)), conj(prop(b), neg(prop(b))))],
    demostrar(Premisas, prop(a), Prueba),
    verificar_proposicional(Premisas, prop(a), Prueba).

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

test(instanciacion_universal_y_modus_ponens) :-
    demostrar_predicados([persona-[ana, bruno]],
        [forall(x, persona, implica(pred(culpable, [var(x)]), pred(sospechoso, [var(x)]))),
         pred(culpable, [ana])],
        pred(sospechoso, [ana]), Prueba),
    assertion(sub_term(aplicacion(ri14, _, _), Prueba)),
    assertion(sub_term(aplicacion(ri1, pred(sospechoso, [ana]), _), Prueba)),
    verificar_predicados([persona-[ana, bruno]],
        [forall(x, persona, implica(pred(culpable, [var(x)]), pred(sospechoso, [var(x)]))),
         pred(culpable, [ana])], pred(sospechoso, [ana]), Prueba).

test(introduccion_existencial) :-
    demostrar_predicados([persona-[ana, bruno]], [pred(culpable, [ana])],
        exists(x, persona, pred(culpable, [var(x)])), Prueba),
    assertion(Prueba = aplicacion(ri15, _, _)),
    verificar_predicados([persona-[ana, bruno]], [pred(culpable, [ana])],
        exists(x, persona, pred(culpable, [var(x)])), Prueba).

test(generalizacion_comprueba_todo_el_conjunto) :-
    demostrar_predicados([persona-[ana, bruno]],
        [pred(culpable, [ana]), pred(culpable, [bruno])],
        forall(x, persona, pred(culpable, [var(x)])), Prueba),
    assertion(Prueba = aplicacion(ri12_dominio_finito, _, [_ , _])),
    verificar_predicados([persona-[ana, bruno]],
        [pred(culpable, [ana]), pred(culpable, [bruno])],
        forall(x, persona, pred(culpable, [var(x)])), Prueba).

test(no_generalizar_si_falta_un_individuo, [fail]) :-
    demostrar_predicados([persona-[ana, bruno]], [pred(culpable, [ana])],
        forall(x, persona, pred(culpable, [var(x)])), _).

test(instanciacion_universal_anidada_y_silogismo_disyuntivo) :-
    Dominio = [persona-[holmes, watson]],
    Premisas =
        [ neg(pred(australia, [holmes]))
        , forall(x, persona,
            implica(pred(vio_canguro, [var(x)]),
                disy(pred(australia, [var(x)]), pred(zoo, [var(x)]))))
        , pred(vio_canguro, [holmes])
        ],
    demostrar_predicados(Dominio, Premisas, pred(zoo, [holmes]), Prueba),
    assertion(sub_term(aplicacion(ri14, _, _), Prueba)),
    assertion(sub_term(aplicacion(silogismo_disyuntivo, pred(zoo, [holmes]), _), Prueba)),
    verificar_predicados(Dominio, Premisas, pred(zoo, [holmes]), Prueba).

test(relacion_simetrica_y_existencial) :-
    Dominio = [persona-[ana, bruno, clara]],
    Premisas =
        [ forall(x, persona,
            forall(y, persona,
                implica(pred(vinculo, [var(x), var(y)]),
                        pred(vinculo, [var(y), var(x)]))))
        , pred(vinculo, [ana, bruno])
        , pred(vinculo, [ana, clara])
        ],
    Meta = exists(u, persona,
        conj(pred(vinculo, [bruno, var(u)]), pred(vinculo, [clara, var(u)]))),
    demostrar_predicados(Dominio, Premisas, Meta, Prueba),
    assertion(sub_term(aplicacion(ri15, _, _), Prueba)),
    assertion(sub_term(aplicacion(ri14, _, _), Prueba)),
    verificar_predicados(Dominio, Premisas, Meta, Prueba).

test(rechazar_instancia_universal_fuera_del_dominio, [fail]) :-
    Prueba = aplicacion(ri14, pred(culpable, [clara]),
        [premisa(1, forall(x, persona, pred(culpable, [var(x)]))) ]),
    verificar_predicados([persona-[ana, bruno]],
        [forall(x, persona, pred(culpable, [var(x)]))],
        pred(culpable, [clara]), Prueba).

:- end_tests(demostrador_proposicional).
