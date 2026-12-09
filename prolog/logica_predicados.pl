:- module(logica_predicados,
          [ modelo/4, analizar/4, imprimir_modelo/1
          , modelo_premisas/4, nucleo_inconsistente/4
          ]).

% Dominios: [persona-[ana,bruno], objeto-[llave]].
% Formulas: prop(N), pred(Nombre,Terminos), neg(F), conj(F,G), disy(F,G),
% implica(F,G), equiv(F,G), forall(Variable,Categoria,F),
% exists(Variable,Categoria,F).
% Los terminos son constantes atomicas o var(Nombre).

modelo(Dominios, Premisas, Consulta, Interpretacion) :-
    atomos_caso(Dominios, [Consulta|Premisas], Atomos),
    asignacion(Atomos, Interpretacion),
    maplist(es_verdadera(Dominios, Interpretacion, []), Premisas),
    es_verdadera(Dominios, Interpretacion, [], Consulta).

analizar(Dominios, Premisas, Consulta, Resultado) :-
    atomos_caso(Dominios, [Consulta|Premisas], Atomos),
    (   \+ modelo_premisas(Dominios, Premisas, Atomos, _)
    ->  Resultado = inconsistente
    ;   \+ modelo(Dominios, Premisas, neg(Consulta), _)
    ->  Resultado = se_deduce
    ;   \+ modelo(Dominios, Premisas, Consulta, _)
    ->  Resultado = se_deduce_negacion
    ;   Resultado = indeterminada
    ).

modelo_premisas(Dominios, Premisas, Atomos, Interpretacion) :-
    asignacion(Atomos, Interpretacion),
    maplist(es_verdadera(Dominios, Interpretacion, []), Premisas).

asignacion([], []).
asignacion([Atomo|Atomos], [Atomo-Valor|Resto]) :-
    member(Valor, [verdadero, falso]),
    asignacion(Atomos, Resto).

es_verdadera(Dominios, Interpretacion, Entorno, Formula) :-
    valor(Dominios, Interpretacion, Entorno, Formula, verdadero).

valor(_, Interpretacion, _, prop(Nombre), Valor) :-
    !, lookup_atom(Interpretacion, prop(Nombre), Valor).
valor(_, Interpretacion, Entorno, pred(Nombre, Terminos), Valor) :-
    !, maplist(resolver_termino(Entorno), Terminos, Individuos),
    lookup_atom(Interpretacion, pred(Nombre, Individuos), Valor).
valor(D, I, E, neg(F), V) :- !, valor(D, I, E, F, A), negar(A, V).
valor(D, I, E, conj(F, G), V) :- !, valor(D, I, E, F, A), valor(D, I, E, G, B), conjuncion(A, B, V).
valor(D, I, E, disy(F, G), V) :- !, valor(D, I, E, F, A), valor(D, I, E, G, B), disyuncion(A, B, V).
valor(D, I, E, implica(F, G), V) :- !, valor(D, I, E, F, A), valor(D, I, E, G, B), implicacion(A, B, V).
valor(D, I, E, equiv(F, G), V) :- !, valor(D, I, E, F, A), valor(D, I, E, G, B), equivalencia(A, B, V).
valor(D, I, E, forall(X, Categoria, F), V) :-
    !, miembros(D, Categoria, Individuos),
    (   forall(member(Individuo, Individuos), valor(D, I, [X-Individuo|E], F, verdadero))
    ->  V = verdadero
    ;   V = falso
    ).
valor(D, I, E, exists(X, Categoria, F), V) :-
    !, miembros(D, Categoria, Individuos),
    (   member(Individuo, Individuos), valor(D, I, [X-Individuo|E], F, verdadero)
    ->  V = verdadero
    ;   V = falso
    ).
valor(_, _, _, Formula, _) :-
    throw(error(domain_error(formula_de_predicados, Formula), _)).

lookup_atom(Interpretacion, Atomo, Valor) :-
    (   memberchk(Atomo-Actual, Interpretacion)
    ->  Valor = Actual
    ;   throw(error(existence_error(atom_ground, Atomo), _))
    ).

resolver_termino(_, Termino, Termino) :- atom(Termino), !.
resolver_termino(Entorno, var(Variable), Individuo) :-
    (   memberchk(Variable-Individuo, Entorno)
    ->  true
    ;   throw(error(existence_error(bound_variable, Variable), _))
    ).

miembros(Dominios, Categoria, Individuos) :-
    (   memberchk(Categoria-Individuos, Dominios)
    ->  true
    ;   throw(error(existence_error(domain, Categoria), _))
    ).

atomos_caso(Dominios, Formulas, Atomos) :-
    validar_dominios(Dominios),
    maplist(atomos_formula(Dominios, []), Formulas, Listas),
    append(Listas, Todas),
    sort(Todas, Atomos).

validar_dominios(Dominios) :-
    must_be(list, Dominios),
    forall(member(Categoria-Individuos, Dominios),
           (must_be(atom, Categoria), must_be(list, Individuos), maplist(must_be(atom), Individuos))).

atomos_formula(_, _, prop(Nombre), [prop(Nombre)]) :- !, must_be(atom, Nombre).
atomos_formula(_, E, pred(Nombre, Terminos), [pred(Nombre, Individuos)]) :-
    !, must_be(atom, Nombre), maplist(resolver_termino(E), Terminos, Individuos).
atomos_formula(D, E, neg(F), Atomos) :- !, atomos_formula(D, E, F, Atomos).
atomos_formula(D, E, conj(F, G), Atomos) :- !, atomos_binarios(D, E, F, G, Atomos).
atomos_formula(D, E, disy(F, G), Atomos) :- !, atomos_binarios(D, E, F, G, Atomos).
atomos_formula(D, E, implica(F, G), Atomos) :- !, atomos_binarios(D, E, F, G, Atomos).
atomos_formula(D, E, equiv(F, G), Atomos) :- !, atomos_binarios(D, E, F, G, Atomos).
atomos_formula(D, E, forall(X, C, F), Atomos) :- !, atomos_cuantificada(D, E, X, C, F, Atomos).
atomos_formula(D, E, exists(X, C, F), Atomos) :- !, atomos_cuantificada(D, E, X, C, F, Atomos).
atomos_formula(_, _, Formula, _) :- throw(error(domain_error(formula_de_predicados, Formula), _)).

atomos_binarios(D, E, F, G, Atomos) :-
    atomos_formula(D, E, F, A), atomos_formula(D, E, G, B), append(A, B, Atomos).

atomos_cuantificada(D, E, X, Categoria, F, Atomos) :-
    miembros(D, Categoria, Individuos),
    findall(Lista,
        (member(Individuo, Individuos), atomos_formula(D, [X-Individuo|E], F, Lista)),
        Listas),
    append(Listas, Atomos).

negar(verdadero, falso).
negar(falso, verdadero).
conjuncion(verdadero, verdadero, verdadero).
conjuncion(_, falso, falso).
conjuncion(falso, _, falso).
disyuncion(falso, falso, falso).
disyuncion(_, verdadero, verdadero).
disyuncion(verdadero, _, verdadero).
implicacion(verdadero, falso, Valor) :- !, Valor = falso.
implicacion(_, _, verdadero) :- !.
equivalencia(A, A, Valor) :- !, Valor = verdadero.
equivalencia(_, _, falso).

% Presenta una interpretacion completa que ha encontrado el motor.
imprimir_modelo(Interpretacion) :-
    forall(member(Atomo-Valor, Interpretacion),
        (write("  "), write_term(Atomo, [quoted(true)]),
         format(" = ~w~n", [Valor]))).

% Devuelve un conjunto inconsistente de tamano minimo entre las premisas.
nucleo_inconsistente(Dominios, Premisas, Indices, Nucleo) :-
    length(Premisas, Cantidad),
    between(1, Cantidad, Tamano),
    combinacion_indices(Tamano, Cantidad, Indices),
    maplist(premisa_por_indice(Premisas), Indices, Nucleo),
    atomos_caso(Dominios, Nucleo, Atomos),
    \+ modelo_premisas(Dominios, Nucleo, Atomos, _), !.

premisa_por_indice(Premisas, Indice, Premisa) :- nth1(Indice, Premisas, Premisa).

combinacion_indices(0, _, []) :- !.
combinacion_indices(K, Maximo, [Indice|Resto]) :-
    K > 0,
    K1 is K - 1,
    between(1, Maximo, Indice),
    Siguiente is Indice + 1,
    combinacion_indices_desde(K1, Maximo, Siguiente, Resto).

combinacion_indices_desde(0, _, _, []) :- !.
combinacion_indices_desde(K, Maximo, Inicio, [Indice|Resto]) :-
    K > 0,
    K1 is K - 1,
    between(Inicio, Maximo, Indice),
    Siguiente is Indice + 1,
    combinacion_indices_desde(K1, Maximo, Siguiente, Resto).
