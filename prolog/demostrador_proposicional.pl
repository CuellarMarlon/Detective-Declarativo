:- module(demostrador_proposicional, [demostrar/3, imprimir_prueba/1]).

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

imprimir_prueba(Prueba) :- imprimir_prueba(Prueba, 0).

imprimir_prueba(premisa(Numero, Formula), Nivel) :-
    sangria(Nivel), formato_formula(Formula, Texto),
    format("Premisa ~d: ~s~n", [Numero, Texto]).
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
titulo_regla(silogismo_disyuntivo, "Silogismo disyuntivo").

formato_formula(prop(Nombre), Texto) :- atom_string(Nombre, Texto).
formato_formula(neg(F), Texto) :-
    formato_formula(F, Interior), string_concat("no ", Interior, Texto).
formato_formula(conj(A, B), Texto) :- formato_binario(A, "y", B, Texto).
formato_formula(disy(A, B), Texto) :- formato_binario(A, "o", B, Texto).
formato_formula(implica(A, B), Texto) :- formato_binario(A, "implica", B, Texto).
formato_formula(equiv(A, B), Texto) :- formato_binario(A, "si_y_solo_si", B, Texto).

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
