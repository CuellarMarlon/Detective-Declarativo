:- module(verificador_proposicional,
          [ verificar_proposicional/3, verificar_predicados/4 ]).

% Verifica un certificado generado por el demostrador. Falla si cualquier
% conclusion, premisa citada, regla o alcance de suposicion es incorrecto.
verificar_proposicional(Premisas, Conclusion, Prueba) :-
    must_be(list, Premisas),
    ground(Premisas-Conclusion-Prueba),
    once(verificar(Premisas, [], Prueba, Conclusion)).

% Verifica certificados de predicados, incluyendo las condiciones del dominio.
verificar_predicados(Dominios, Premisas, Conclusion, Prueba) :-
    must_be(list, Dominios),
    must_be(list, Premisas),
    ground(Dominios-Premisas-Conclusion-Prueba),
    once(verificar_fol(Dominios, Premisas, [], Prueba, Conclusion)).

verificar_fol(_, Premisas, _, premisa(Numero, Formula), Formula) :-
    integer(Numero), nth1(Numero, Premisas, Formula).
verificar_fol(_, _, Suposiciones, supuesto(Formula), Formula) :-
    memberchk(Formula, Suposiciones).
verificar_fol(D, P, S, hecho(Formula, Justificacion), Formula) :-
    verificar_fol(D, P, S, Justificacion, Formula).
verificar_fol(D, P, S, aplicacion(ri1, B, [PA, PI]), B) :-
    verificar_fol(D, P, S, PA, A), verificar_fol(D, P, S, PI, implica(A, B)).
verificar_fol(D, P, S, aplicacion(ri3, conj(A, B), [PA, PB]), conj(A, B)) :-
    verificar_fol(D, P, S, PA, A), verificar_fol(D, P, S, PB, B).
verificar_fol(D, P, S, aplicacion(ri4a, A, [PC]), A) :-
    verificar_fol(D, P, S, PC, conj(A, _)).
verificar_fol(D, P, S, aplicacion(ri4b, B, [PC]), B) :-
    verificar_fol(D, P, S, PC, conj(_, B)).
verificar_fol(D, P, S, aplicacion(ri5_izquierda, disy(A, B), [PA]), disy(A, B)) :-
    verificar_fol(D, P, S, PA, A).
verificar_fol(D, P, S, aplicacion(ri5_derecha, disy(A, B), [PB]), disy(A, B)) :-
    verificar_fol(D, P, S, PB, B).
verificar_fol(D, P, S, aplicacion(ri7, neg(A), [PI, PN]), neg(A)) :-
    verificar_fol(D, P, S, PI, implica(A, B)), verificar_fol(D, P, S, PN, neg(B)).
verificar_fol(D, P, S, aplicacion(silogismo_disyuntivo, B, [PD, PNA]), B) :-
    verificar_fol(D, P, S, PD, disy(A, B)), verificar_fol(D, P, S, PNA, neg(A)).
verificar_fol(D, P, S, aplicacion(silogismo_disyuntivo, A, [PD, PNB]), A) :-
    verificar_fol(D, P, S, PD, disy(A, B)), verificar_fol(D, P, S, PNB, neg(B)).
verificar_fol(D, P, S, aplicacion(ri11, equiv(A, B), [PAB, PBA]), equiv(A, B)) :-
    verificar_fol(D, P, S, PAB, implica(A, B)), verificar_fol(D, P, S, PBA, implica(B, A)).
verificar_fol(D, P, S, subprueba(ri2, supone(A), PB, implica(A, B)), implica(A, B)) :-
    verificar_fol(D, P, [A|S], PB, B).
verificar_fol(D, P, S,
        aplicacion(ri9a, Conclusion, [contradiccion(PA, PNA)]), Conclusion) :-
    verificar_contradiccion_fol(D, P, [neg(Conclusion)|S], PA, PNA).
verificar_fol(D, P, S, ley_l17_doble_negacion(PPrueba), Conclusion) :-
    verificar_fol(D, P, S, PPrueba, neg(neg(Conclusion))).
verificar_fol(D, P, S, aplicacion(ri14, Instancia, [PUniversal]), Instancia) :-
    verificar_fol(D, P, S, PUniversal, forall(Variable, Categoria, Formula)),
    memberchk(Categoria-Individuos, D),
    member(Individuo, Individuos),
    sustituir_fol(Variable, Individuo, Formula, Instancia).
verificar_fol(D, P, S, aplicacion(ri15, exists(Variable, Categoria, Formula), [PInstancia]),
        exists(Variable, Categoria, Formula)) :-
    verificar_fol(D, P, S, PInstancia, Instancia),
    memberchk(Categoria-Individuos, D),
    member(Individuo, Individuos),
    sustituir_fol(Variable, Individuo, Formula, Instancia).
verificar_fol(D, P, S,
        aplicacion(ri12_dominio_finito, forall(Variable, Categoria, Formula), Pruebas),
        forall(Variable, Categoria, Formula)) :-
    memberchk(Categoria-Individuos, D),
    Individuos \= [],
    maplist(verificar_instancia_fol(D, P, S, Variable, Formula), Individuos, Pruebas).

verificar_instancia_fol(D, P, S, Variable, Formula, Individuo, Prueba) :-
    sustituir_fol(Variable, Individuo, Formula, Instancia),
    verificar_fol(D, P, S, Prueba, Instancia).

verificar_contradiccion_fol(D, P, S, PA, PNegA) :-
    verificar_fol(D, P, S, PA, A), verificar_fol(D, P, S, PNegA, neg(A)), !.
verificar_contradiccion_fol(D, P, S, PNegA, PA) :-
    verificar_fol(D, P, S, PNegA, neg(A)), verificar_fol(D, P, S, PA, A).

sustituir_fol(Variable, Individuo, Formula, Resultado) :-
    sustituir_formula_fol(Variable, Individuo, [], Formula, Resultado).
sustituir_formula_fol(V, I, L, pred(N, Ts), pred(N, Rs)) :- !,
    maplist(sustituir_termino_fol(V, I, L), Ts, Rs).
sustituir_formula_fol(_, _, _, prop(N), prop(N)) :- !.
sustituir_formula_fol(V, I, L, neg(F), neg(R)) :- !, sustituir_formula_fol(V, I, L, F, R).
sustituir_formula_fol(V, I, L, conj(A, B), conj(RA, RB)) :- !,
    sustituir_formula_fol(V, I, L, A, RA), sustituir_formula_fol(V, I, L, B, RB).
sustituir_formula_fol(V, I, L, disy(A, B), disy(RA, RB)) :- !,
    sustituir_formula_fol(V, I, L, A, RA), sustituir_formula_fol(V, I, L, B, RB).
sustituir_formula_fol(V, I, L, implica(A, B), implica(RA, RB)) :- !,
    sustituir_formula_fol(V, I, L, A, RA), sustituir_formula_fol(V, I, L, B, RB).
sustituir_formula_fol(V, I, L, equiv(A, B), equiv(RA, RB)) :- !,
    sustituir_formula_fol(V, I, L, A, RA), sustituir_formula_fol(V, I, L, B, RB).
sustituir_formula_fol(V, I, L, forall(X, C, F), forall(X, C, R)) :- !,
    sustituir_formula_fol(V, I, [X|L], F, R).
sustituir_formula_fol(V, I, L, exists(X, C, F), exists(X, C, R)) :- !,
    sustituir_formula_fol(V, I, [X|L], F, R).
sustituir_termino_fol(V, I, L, var(X), Nuevo) :-
    (X == V, \+ memberchk(X, L) -> Nuevo = I ; Nuevo = var(X)), !.
sustituir_termino_fol(_, _, _, T, T).

verificar(Premisas, _, premisa(Numero, Formula), Formula) :-
    integer(Numero),
    nth1(Numero, Premisas, Premisa),
    Premisa == Formula.
verificar(_, Suposiciones, supuesto(Formula), Formula) :-
    memberchk(Formula, Suposiciones).
verificar(Premisas, Suposiciones, hecho(Formula, Justificacion), Formula) :-
    verificar(Premisas, Suposiciones, Justificacion, Formula).

verificar(Premisas, Suposiciones,
        aplicacion(ri1, B, [PruebaA, PruebaImplicacion]), B) :-
    verificar(Premisas, Suposiciones, PruebaA, A),
    verificar(Premisas, Suposiciones, PruebaImplicacion, implica(A, B)).
verificar(Premisas, Suposiciones,
        aplicacion(ri3, conj(A, B), [PruebaA, PruebaB]), conj(A, B)) :-
    verificar(Premisas, Suposiciones, PruebaA, A),
    verificar(Premisas, Suposiciones, PruebaB, B).
verificar(Premisas, Suposiciones,
        aplicacion(ri4a, A, [PruebaConjuncion]), A) :-
    verificar(Premisas, Suposiciones, PruebaConjuncion, conj(A, _)).
verificar(Premisas, Suposiciones,
        aplicacion(ri4b, B, [PruebaConjuncion]), B) :-
    verificar(Premisas, Suposiciones, PruebaConjuncion, conj(_, B)).
verificar(Premisas, Suposiciones,
        aplicacion(ri5_izquierda, disy(A, B), [PruebaA]), disy(A, B)) :-
    verificar(Premisas, Suposiciones, PruebaA, A).
verificar(Premisas, Suposiciones,
        aplicacion(ri5_derecha, disy(A, B), [PruebaB]), disy(A, B)) :-
    verificar(Premisas, Suposiciones, PruebaB, B).
verificar(Premisas, Suposiciones,
        aplicacion(ri7, neg(A), [PruebaImplicacion, PruebaNegB]), neg(A)) :-
    verificar(Premisas, Suposiciones, PruebaImplicacion, implica(A, B)),
    verificar(Premisas, Suposiciones, PruebaNegB, neg(B)).
verificar(Premisas, Suposiciones,
        aplicacion(silogismo_disyuntivo, B, [PruebaDisyuncion, PruebaNegA]), B) :-
    verificar(Premisas, Suposiciones, PruebaDisyuncion, disy(A, B)),
    verificar(Premisas, Suposiciones, PruebaNegA, neg(A)).
verificar(Premisas, Suposiciones,
        aplicacion(silogismo_disyuntivo, A, [PruebaDisyuncion, PruebaNegB]), A) :-
    verificar(Premisas, Suposiciones, PruebaDisyuncion, disy(A, B)),
    verificar(Premisas, Suposiciones, PruebaNegB, neg(B)).
verificar(Premisas, Suposiciones,
        aplicacion(ri11, equiv(A, B), [PruebaAB, PruebaBA]), equiv(A, B)) :-
    verificar(Premisas, Suposiciones, PruebaAB, implica(A, B)),
    verificar(Premisas, Suposiciones, PruebaBA, implica(B, A)).
verificar(Premisas, Suposiciones,
        subprueba(ri2, supone(A), PruebaB, implica(A, B)), implica(A, B)) :-
verificar(Premisas, [A|Suposiciones], PruebaB, B).
verificar(Premisas, Suposiciones,
        aplicacion(ri9a, Conclusion, [contradiccion(PruebaA, PruebaNegA)]), Conclusion) :-
    NegConclusion = neg(Conclusion),
    verificar_contradiccion(Premisas, [NegConclusion|Suposiciones],
                            PruebaA, PruebaNegA).
verificar(Premisas, Suposiciones,
        ley_l17_doble_negacion(Prueba), Conclusion) :-
    verificar(Premisas, Suposiciones, Prueba, neg(neg(Conclusion))).

verificar_contradiccion(Premisas, Suposiciones, PruebaA, PruebaNegA) :-
    verificar(Premisas, Suposiciones, PruebaA, A),
    verificar(Premisas, Suposiciones, PruebaNegA, neg(A)), !.
verificar_contradiccion(Premisas, Suposiciones, PruebaA, PruebaNegA) :-
    verificar(Premisas, Suposiciones, PruebaA, neg(A)),
    verificar(Premisas, Suposiciones, PruebaNegA, A).
