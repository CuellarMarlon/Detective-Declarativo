:- module(logica_proposicional, [modelo/3, analizar/3]).

% Formulas: prop(Nombre), neg(F), conj(F,G), disy(F,G),
% implica(F,G) y equiv(F,G). Una interpretacion contiene Nombre-Valor.

% Busca interpretaciones que hacen verdaderas las premisas y la consulta.
modelo(Premisas, Consulta, Interpretacion) :-
    variables_caso(Premisas, Consulta, Variables),
    interpretacion(Variables, Interpretacion),
    maplist(es_verdadera(Interpretacion), Premisas),
    es_verdadera(Interpretacion, Consulta).

% La inconsistencia se comprueba antes de clasificar una conclusion.
analizar(Premisas, Consulta, Resultado) :-
    variables_caso(Premisas, Consulta, Variables),
    (   \+ modelo_premisas(Premisas, Variables, _)
    ->  Resultado = inconsistente
    ;   \+ modelo(Premisas, neg(Consulta), _)
    ->  Resultado = se_deduce
    ;   \+ modelo(Premisas, Consulta, _)
    ->  Resultado = se_deduce_negacion
    ;   Resultado = indeterminada
    ).

modelo_premisas(Premisas, Variables, Interpretacion) :-
    interpretacion(Variables, Interpretacion),
    maplist(es_verdadera(Interpretacion), Premisas).

variables_caso(Premisas, Consulta, Variables) :-
    must_be(list, Premisas),
    maplist(variables_formula, [Consulta|Premisas], Listas),
    append(Listas, Todas),
    sort(Todas, Variables).

variables_formula(prop(Nombre), [Nombre]) :- !, must_be(atom, Nombre).
variables_formula(neg(F), Variables) :- !, variables_formula(F, Variables).
variables_formula(conj(F, G), Variables) :- !, variables_binarias(F, G, Variables).
variables_formula(disy(F, G), Variables) :- !, variables_binarias(F, G, Variables).
variables_formula(implica(F, G), Variables) :- !, variables_binarias(F, G, Variables).
variables_formula(equiv(F, G), Variables) :- !, variables_binarias(F, G, Variables).
variables_formula(Formula, _) :- throw(error(domain_error(formula_proposicional, Formula), _)).

variables_binarias(F, G, Variables) :-
    variables_formula(F, VariablesF),
    variables_formula(G, VariablesG),
    append(VariablesF, VariablesG, Variables).

interpretacion([], []).
interpretacion([Nombre|Nombres], [Nombre-Valor|Resto]) :-
    member(Valor, [verdadero, falso]),
    interpretacion(Nombres, Resto).

es_verdadera(Interpretacion, Formula) :- valor(Formula, Interpretacion, verdadero).

valor(prop(Nombre), Interpretacion, Valor) :- memberchk(Nombre-Valor, Interpretacion).
valor(neg(F), I, Valor) :- valor(F, I, A), negacion(A, Valor).
valor(conj(F, G), I, Valor) :- valor(F, I, A), valor(G, I, B), conjuncion(A, B, Valor).
valor(disy(F, G), I, Valor) :- valor(F, I, A), valor(G, I, B), disyuncion(A, B, Valor).
valor(implica(F, G), I, Valor) :- valor(F, I, A), valor(G, I, B), implicacion(A, B, Valor).
valor(equiv(F, G), I, Valor) :- valor(F, I, A), valor(G, I, B), equivalencia(A, B, Valor).

negacion(verdadero, falso).
negacion(falso, verdadero).
conjuncion(verdadero, verdadero, verdadero).
conjuncion(verdadero, falso, falso).
conjuncion(falso, verdadero, falso).
conjuncion(falso, falso, falso).
disyuncion(verdadero, verdadero, verdadero).
disyuncion(verdadero, falso, verdadero).
disyuncion(falso, verdadero, verdadero).
disyuncion(falso, falso, falso).
implicacion(verdadero, verdadero, verdadero).
implicacion(verdadero, falso, falso).
implicacion(falso, verdadero, verdadero).
implicacion(falso, falso, verdadero).
equivalencia(verdadero, verdadero, verdadero).
equivalencia(verdadero, falso, falso).
equivalencia(falso, verdadero, falso).
equivalencia(falso, falso, verdadero).
