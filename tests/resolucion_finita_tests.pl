:- begin_tests(resolucion_finita).
:- use_module('../prolog/resolucion_finita').

test(proposicional_resuelve_modus_ponens) :-
    Premisas = [prop(a), implica(prop(a), prop(b))],
    construir_certificado([], Premisas, prop(b), Certificado),
    verificar_certificado([], Premisas, prop(b), Certificado),
    assertion(Certificado = certificado(_, _, Entradas, _, _)),
    assertion(member(entrada(_, [], _), Entradas)).

test(rechazar_certificado_alterado, [fail]) :-
    Premisas = [prop(a), implica(prop(a), prop(b))],
    construir_certificado([], Premisas, prop(b), certificado(D, F, E, I, M)),
    select(entrada(Id, Clausula, resolucion(P1, P2, Pivote)), E, Resto),
    Clausula \= [literal(prop(z), positivo)],
    append(Resto, [entrada(Id, [literal(prop(z), positivo)], resolucion(P1, P2, Pivote))], Falsificado),
    verificar_certificado([], Premisas, prop(b), certificado(D, F, Falsificado, I, M)).

test(predicados_y_cuantificador_universal) :-
    D = [persona-[ana, bruno]],
    P = [forall(x, persona,
            implica(pred(culpable, [var(x)]), pred(sospechoso, [var(x)]))),
         pred(culpable, [ana])],
    Q = pred(sospechoso, [ana]),
    construir_certificado(D, P, Q, Certificado),
    verificar_certificado(D, P, Q, Certificado).

test(cuantificador_universal_en_conjunto_vacio) :-
    D = [persona-[]],
    Q = forall(x, persona, pred(culpable, [var(x)])),
    construir_certificado(D, [], Q, Certificado),
    verificar_certificado(D, [], Q, Certificado).

test(existencial_imposible_en_conjunto_vacio) :-
    D = [persona-[]],
    Q = neg(exists(x, persona, pred(culpable, [var(x)]))),
    construir_certificado(D, [], Q, Certificado),
    verificar_certificado(D, [], Q, Certificado).

test(no_seguridad_si_hay_contraejemplo, [fail]) :-
    construir_certificado([], [implica(prop(a), prop(b))], prop(b), _).

test(clausificacion_de_equivalencia) :-
    P = [equiv(prop(a), prop(b)), prop(a)],
    construir_certificado([], P, prop(b), Certificado),
    verificar_certificado([], P, prop(b), Certificado).

test(relaciones_con_cuantificadores_anidados) :-
    D = [persona-[ana, bruno, clara]],
    P = [forall(x, persona,
            forall(y, persona,
                implica(pred(vinculo, [var(x), var(y)]),
                        pred(vinculo, [var(y), var(x)])))),
         pred(vinculo, [ana, bruno]),
         pred(vinculo, [ana, clara])],
    Q = exists(u, persona,
        conj(pred(vinculo, [bruno, var(u)]), pred(vinculo, [clara, var(u)]))),
    construir_certificado(D, P, Q, Certificado),
    verificar_certificado(D, P, Q, Certificado).

test(eliminacion_existencial_por_expansion_finita) :-
    D = [persona-[ana, bruno]],
    P = [exists(x, persona,
            conj(pred(culpable, [var(x)]), pred(ayudo, [var(x), ana])))],
    Q = exists(y, persona, pred(culpable, [var(y)])),
    construir_certificado(D, P, Q, Certificado),
    verificar_certificado(D, P, Q, Certificado).

:- end_tests(resolucion_finita).
