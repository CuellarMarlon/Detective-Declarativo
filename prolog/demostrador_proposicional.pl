:- module(demostrador_proposicional,
          [ demostrar/3, demostrar_predicados/4, imprimir_prueba/1 ]).

% demostrar(+Premisas, +Meta, -Prueba)
% Construye una prueba con RI1, RI2, RI3, RI4a/b, RI5, RI7,
% silogismo disyuntivo, doble negacion o reduccion al absurdo RI9a.
% Prueba es un arbol; cada hoja y regla conserva su justificacion.

demostrar(Premisas, Meta, Prueba) :-
    must_be(list, Premisas),
    maplist(formula_proposicional, Premisas),
    formula_proposicional(Meta),
    hechos_iniciales(Premisas, Hechos),
    probar(Meta, Hechos, 14, [], Prueba).

% Las categorias son dominios finitos y completos para este caso.
demostrar_predicados(Dominios, Premisas, Meta, Prueba) :-
    must_be(list, Dominios),
    maplist(formula_predicados, Premisas),
    formula_predicados(Meta),
    hechos_predicados(Dominios, Premisas, Hechos),
    probar_predicados(Dominios, Meta, Hechos, 14, [], Prueba).

hechos_predicados(Dominios, Premisas, Hechos) :-
    hechos_predicados(Premisas, Dominios, 1, Hechos).

hechos_predicados([], _, _, []).
hechos_predicados([Formula|Resto], Dominios, Numero, Hechos) :-
    expandir_universales(Dominios, Formula, premisa(Numero, Formula), Instancias),
    Siguiente is Numero + 1,
    hechos_predicados(Resto, Dominios, Siguiente, Demas),
    append([hecho(Formula, premisa(Numero, Formula))|Instancias], Demas, Hechos).

expandir_universales(Dominios, forall(Variable, Categoria, Formula), Prueba, Hechos) :-
    !, miembros_categoria(Dominios, Categoria, Individuos),
    expandir_instancias(Individuos, Variable, Formula, Prueba, Dominios, Hechos).
expandir_universales(_, _, _, []).

expandir_instancias([], _, _, _, _, []).
expandir_instancias([Individuo|Resto], Variable, Formula, PruebaBase, Dominios,
        Hechos) :-
    sustituir(Variable, Individuo, Formula, Instancia),
    Instanciado = hecho(Instancia, aplicacion(ri14, Instancia, [PruebaBase])),
    expandir_universales(Dominios, Instancia, Instanciado, Anidadas),
    expandir_instancias(Resto, Variable, Formula, PruebaBase, Dominios, Restantes),
    append([Instanciado|Anidadas], Restantes, Hechos).

probar_predicados(Dominios, exists(Variable, Categoria, Formula), Hechos, Profundidad,
        Visitadas, aplicacion(ri15, exists(Variable, Categoria, Formula), [Prueba])) :-
    miembros_categoria(Dominios, Categoria, Individuos),
    siguiente_nivel(Profundidad, Resto),
    member(Individuo, Individuos),
    sustituir(Variable, Individuo, Formula, Instancia),
    probar(Instancia, Hechos, Resto, Visitadas, Prueba), !.
probar_predicados(Dominios, forall(Variable, Categoria, Formula), Hechos, Profundidad,
        Visitadas, aplicacion(ri12_dominio_finito,
            forall(Variable, Categoria, Formula), Pruebas)) :-
    miembros_categoria(Dominios, Categoria, Individuos),
    Individuos \= [],
    siguiente_nivel(Profundidad, Resto),
    maplist(probar_instancia(Variable, Formula, Hechos, Resto, Visitadas),
        Individuos, Pruebas), !.
probar_predicados(_, Meta, Hechos, Profundidad, Visitadas, Prueba) :-
    probar(Meta, Hechos, Profundidad, Visitadas, Prueba).

probar_instancia(Variable, Formula, Hechos, Profundidad, Visitadas, Individuo, Prueba) :-
    sustituir(Variable, Individuo, Formula, Instancia),
    probar(Instancia, Hechos, Profundidad, Visitadas, Prueba).

miembros_categoria(Dominios, Categoria, Individuos) :-
    (memberchk(Categoria-Individuos, Dominios) -> true
    ; throw(error(existence_error(domain, Categoria), _))).

sustituir(Variable, Individuo, Formula, Resultado) :-
    sustituir_formula(Variable, Individuo, [], Formula, Resultado).

sustituir_formula(V, I, L, pred(N, Ts), pred(N, Rs)) :- !,
    maplist(sustituir_termino(V, I, L), Ts, Rs).
sustituir_formula(_, _, _, prop(N), prop(N)) :- !.
sustituir_formula(V, I, L, neg(F), neg(R)) :- !, sustituir_formula(V, I, L, F, R).
sustituir_formula(V, I, L, conj(A, B), conj(RA, RB)) :- !,
    sustituir_formula(V, I, L, A, RA), sustituir_formula(V, I, L, B, RB).
sustituir_formula(V, I, L, disy(A, B), disy(RA, RB)) :- !,
    sustituir_formula(V, I, L, A, RA), sustituir_formula(V, I, L, B, RB).
sustituir_formula(V, I, L, implica(A, B), implica(RA, RB)) :- !,
    sustituir_formula(V, I, L, A, RA), sustituir_formula(V, I, L, B, RB).
sustituir_formula(V, I, L, equiv(A, B), equiv(RA, RB)) :- !,
    sustituir_formula(V, I, L, A, RA), sustituir_formula(V, I, L, B, RB).
sustituir_formula(V, I, L, forall(X, C, F), forall(X, C, R)) :- !,
    sustituir_formula(V, I, [X|L], F, R).
sustituir_formula(V, I, L, exists(X, C, F), exists(X, C, R)) :- !,
    sustituir_formula(V, I, [X|L], F, R).

sustituir_termino(V, I, L, var(X), Nuevo) :-
    (X == V, \+ memberchk(X, L) -> Nuevo = I ; Nuevo = var(X)), !.
sustituir_termino(_, _, _, Termino, Termino).

formula_predicados(prop(N)) :- atom(N).
formula_predicados(pred(N, Ts)) :- atom(N), maplist(termino_predicado, Ts).
formula_predicados(neg(F)) :- formula_predicados(F).
formula_predicados(conj(A, B)) :- formula_predicados(A), formula_predicados(B).
formula_predicados(disy(A, B)) :- formula_predicados(A), formula_predicados(B).
formula_predicados(implica(A, B)) :- formula_predicados(A), formula_predicados(B).
formula_predicados(equiv(A, B)) :- formula_predicados(A), formula_predicados(B).
formula_predicados(forall(X, C, F)) :- atom(X), atom(C), formula_predicados(F).
formula_predicados(exists(X, C, F)) :- atom(X), atom(C), formula_predicados(F).
termino_predicado(T) :- atom(T).
termino_predicado(var(X)) :- atom(X).

imprimir_prueba(Prueba) :- imprimir_prueba(Prueba, 0).

imprimir_prueba(premisa(Numero, Formula), Nivel) :-
    sangria(Nivel), formato_formula(Formula, Texto),
    format("Premisa ~d: ~s~n", [Numero, Texto]).
imprimir_prueba(hecho(_, Justificacion), Nivel) :-
    imprimir_prueba(Justificacion, Nivel).
imprimir_prueba(supuesto(Formula), Nivel) :-
    sangria(Nivel), formato_formula(Formula, Texto),
    format("Suposicion temporal: ~s~n", [Texto]).
imprimir_prueba(aplicacion(Regla, Formula, Pruebas), Nivel) :-
    titulo_regla(Regla, Titulo), formato_formula(Formula, Texto),
    sangria(Nivel), format("~s: ~s~n", [Titulo, Texto]),
    Siguiente is Nivel + 1,
    maplist(imprimir_prueba_nivel(Siguiente), Pruebas).
imprimir_prueba(ley_l17_doble_negacion(Prueba), Nivel) :-
    sangria(Nivel), format("Ley L17 — Doble negacion~n", []),
    Siguiente is Nivel + 1,
    imprimir_prueba(Prueba, Siguiente).
imprimir_prueba(subprueba(ri2, supone(Formula), Prueba, Conclusion), Nivel) :-
    sangria(Nivel), formato_formula(Formula, Texto),
    format("Prueba condicional RI2: suponemos ~s~n", [Texto]),
    Siguiente is Nivel + 1,
    imprimir_prueba(supuesto(Formula), Siguiente),
    imprimir_prueba(Prueba, Siguiente),
    formato_formula(Conclusion, Resultado),
    sangria(Nivel), format("Concluimos: ~s~n", [Resultado]).
imprimir_prueba(contradiccion(PruebaA, PruebaNegA), Nivel) :-
    sangria(Nivel), format("Se obtiene una contradiccion:~n", []),
    Siguiente is Nivel + 1,
    imprimir_prueba_nivel(Siguiente, PruebaA),
    imprimir_prueba_nivel(Siguiente, PruebaNegA).

imprimir_prueba_nivel(Nivel, Prueba) :- imprimir_prueba(Prueba, Nivel).
sangria(Nivel) :- forall(between(1, Nivel, _), write("  ")).

titulo_regla(ri1, "RI1 — Modus ponens").
titulo_regla(ri3, "RI3 — Introduccion de la conjuncion").
titulo_regla(ri4a, "RI4a — Eliminacion de la conjuncion").
titulo_regla(ri4b, "RI4b — Eliminacion de la conjuncion").
titulo_regla(ri5_izquierda, "RI5 — Introduccion de la disyuncion").
titulo_regla(ri5_derecha, "RI5 — Introduccion de la disyuncion").
titulo_regla(ri7, "RI7 — Modus tollens").
titulo_regla(ri9a, "RI9a — Reduccion al absurdo").
titulo_regla(ri11, "RI11 — Introduccion de la equivalencia").
titulo_regla(ri14, "RI14 — Instanciacion universal").
titulo_regla(ri15, "RI15 — Introduccion del existencial").
titulo_regla(ri12_dominio_finito, "RI12 — Generalizacion, comprobando el dominio finito completo").
titulo_regla(silogismo_disyuntivo, "Silogismo disyuntivo").

formato_formula(prop(Nombre), Texto) :- atom_string(Nombre, Texto).
formato_formula(pred(Nombre, Terminos), Texto) :-
    atom_string(Nombre, NombreTexto), maplist(formato_termino, Terminos, Textos),
    atomic_list_concat(Textos, ", ", Argumentos),
    format(string(Texto), "~s(~w)", [NombreTexto, Argumentos]).
formato_formula(neg(F), Texto) :-
    formato_formula(F, Interior), string_concat("no ", Interior, Texto).
formato_formula(conj(A, B), Texto) :- formato_binario(A, "y", B, Texto).
formato_formula(disy(A, B), Texto) :- formato_binario(A, "o", B, Texto).
formato_formula(implica(A, B), Texto) :- formato_binario(A, "implica", B, Texto).
formato_formula(equiv(A, B), Texto) :- formato_binario(A, "si_y_solo_si", B, Texto).
formato_formula(forall(X, Categoria, F), Texto) :-
    formato_formula(F, Interior), atom_string(X, Variable), atom_string(Categoria, Conjunto),
    format(string(Texto), "para todo ~s en ~s: ~s", [Variable, Conjunto, Interior]).
formato_formula(exists(X, Categoria, F), Texto) :-
    formato_formula(F, Interior), atom_string(X, Variable), atom_string(Categoria, Conjunto),
    format(string(Texto), "existe ~s en ~s: ~s", [Variable, Conjunto, Interior]).

formato_termino(var(Variable), Texto) :- atom_string(Variable, Texto).
formato_termino(Individuo, Texto) :- atom_string(Individuo, Texto).

formato_binario(A, Operador, B, Texto) :-
    formato_formula(A, TextoA), formato_formula(B, TextoB),
    format(string(Texto), "(~s ~s ~s)", [TextoA, Operador, TextoB]).

hechos_iniciales(Premisas, Hechos) :-
    hechos_premisa(Premisas, 1, Hechos).

hechos_premisa([], _, []).
hechos_premisa([Formula|Resto], Numero,
               [hecho(Formula, premisa(Numero, Formula))|Hechos]) :-
    Siguiente is Numero + 1,
    hechos_premisa(Resto, Siguiente, Hechos).

probar(Meta, Hechos, _, _, Prueba) :-
    member(hecho(Meta, Prueba), Hechos), !.
probar(conj(A, B), Hechos, Profundidad, Visitadas,
       aplicacion(ri3, conj(A, B), [PruebaA, PruebaB])) :-
    siguiente_nivel(Profundidad, Resto),
    probar(A, Hechos, Resto, Visitadas, PruebaA),
    probar(B, Hechos, Resto, Visitadas, PruebaB), !.
probar(disy(A, B), Hechos, Profundidad, Visitadas,
       aplicacion(ri5_izquierda, disy(A, B), [PruebaA])) :-
    siguiente_nivel(Profundidad, Resto),
    probar(A, Hechos, Resto, Visitadas, PruebaA), !.
probar(disy(A, B), Hechos, Profundidad, Visitadas,
       aplicacion(ri5_derecha, disy(A, B), [PruebaB])) :-
    siguiente_nivel(Profundidad, Resto),
    probar(B, Hechos, Resto, Visitadas, PruebaB), !.
probar(implica(A, B), Hechos, Profundidad, Visitadas,
       subprueba(ri2, supone(A), PruebaB, implica(A, B))) :-
    siguiente_nivel(Profundidad, Resto),
    \+ memberchk(implica(A, B), Visitadas),
    probar(B, [hecho(A, supuesto(A))|Hechos], Resto,
           [implica(A, B)|Visitadas], PruebaB), !.
probar(equiv(A, B), Hechos, Profundidad, Visitadas,
       aplicacion(ri11, equiv(A, B), [PruebaAB, PruebaBA])) :-
    siguiente_nivel(Profundidad, Resto),
    probar(implica(A, B), Hechos, Resto, Visitadas, PruebaAB),
    probar(implica(B, A), Hechos, Resto, Visitadas, PruebaBA), !.
probar(Meta, Hechos, _, _, Prueba) :-
    cierre_hasta(Hechos, Meta, Prueba), !.
probar(Meta, Hechos, Profundidad, Visitadas,
       aplicacion(ri9a, Meta, [PruebaContradiccion])) :-
    siguiente_nivel(Profundidad, Resto),
    \+ memberchk(Meta, Visitadas),
    cierre_completo([hecho(neg(Meta), supuesto(neg(Meta)))|Hechos], Cerrados),
    contradiccion(Cerrados, PruebaContradiccion),
    Resto >= 0, !.

siguiente_nivel(Profundidad, Resto) :-
    Profundidad > 0,
    Resto is Profundidad - 1.

cierre_hasta(Hechos, Meta, Prueba) :-
    (   memberchk(hecho(Meta, Prueba), Hechos)
    ->  true
    ;   paso_inferencia(Hechos, Nuevo),
        \+ formula_en_hechos(Nuevo, Hechos),
        agregar_hecho(Nuevo, Hechos, Siguientes),
        cierre_hasta(Siguientes, Meta, Prueba)
    ).

cierre_completo(Hechos, Cerrados) :-
    (   paso_inferencia(Hechos, Nuevo),
        \+ formula_en_hechos(Nuevo, Hechos)
    ->  agregar_hecho(Nuevo, Hechos, Siguientes),
        cierre_completo(Siguientes, Cerrados)
    ;   Cerrados = Hechos
    ).

formula_en_hechos(hecho(Formula, _), Hechos) :-
    memberchk(hecho(Formula, _), Hechos).

agregar_hecho(Nuevo, Hechos, Hechos) :- formula_en_hechos(Nuevo, Hechos), !.
agregar_hecho(Nuevo, Hechos, [Nuevo|Hechos]).

paso_inferencia(Hechos, hecho(A, aplicacion(ri4a, A, [Prueba]))) :-
    member(hecho(conj(A, _), PruebaConjuncion), Hechos),
    Prueba = PruebaConjuncion.
paso_inferencia(Hechos, hecho(B, aplicacion(ri4b, B, [Prueba]))) :-
    member(hecho(conj(_, B), PruebaConjuncion), Hechos),
    Prueba = PruebaConjuncion.
paso_inferencia(Hechos, hecho(B, aplicacion(ri1, B, [PruebaA, PruebaImplica]))) :-
    member(hecho(implica(A, B), PruebaImplica), Hechos),
    member(hecho(A, PruebaA), Hechos).
paso_inferencia(Hechos, hecho(neg(A), aplicacion(ri7, neg(A), [PruebaImplica, PruebaNegB]))) :-
    member(hecho(implica(A, B), PruebaImplica), Hechos),
    member(hecho(neg(B), PruebaNegB), Hechos).
paso_inferencia(Hechos, hecho(B, aplicacion(silogismo_disyuntivo, B, [PruebaDisy, PruebaNegA]))) :-
    member(hecho(disy(A, B), PruebaDisy), Hechos),
    member(hecho(neg(A), PruebaNegA), Hechos).
paso_inferencia(Hechos, hecho(A, aplicacion(silogismo_disyuntivo, A, [PruebaDisy, PruebaNegB]))) :-
    member(hecho(disy(A, B), PruebaDisy), Hechos),
    member(hecho(neg(B), PruebaNegB), Hechos).
paso_inferencia(Hechos, hecho(F, ley_l17_doble_negacion(Prueba))) :-
    member(hecho(neg(neg(F)), Prueba), Hechos).

contradiccion(Hechos, contradiccion(PruebaA, PruebaNegA)) :-
    member(hecho(F, PruebaA), Hechos),
    member(hecho(neg(F), PruebaNegA), Hechos), !.

formula_proposicional(prop(N)) :- atom(N).
formula_proposicional(neg(F)) :- formula_proposicional(F).
formula_proposicional(conj(A, B)) :- formula_proposicional(A), formula_proposicional(B).
formula_proposicional(disy(A, B)) :- formula_proposicional(A), formula_proposicional(B).
formula_proposicional(implica(A, B)) :- formula_proposicional(A), formula_proposicional(B).
formula_proposicional(equiv(A, B)) :- formula_proposicional(A), formula_proposicional(B).
