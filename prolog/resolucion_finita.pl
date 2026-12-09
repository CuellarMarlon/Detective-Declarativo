:- module(resolucion_finita,
          [ construir_certificado/4
          , verificar_certificado/4
          , imprimir_certificado/1
          ]).

% Proporciona demostraciones completas por refutacion para formulas
% proposicionales y de predicados con dominios finitos explicitos.

construir_certificado(Dominios, Premisas, Meta, Certificado) :-
    validar_dominios(Dominios),
    maplist(formula_valida, Premisas),
    formula_valida(Meta),
    fuentes_cnf(Dominios, Premisas, Meta, Fuentes),
    clausulas_iniciales(Fuentes, Iniciales),
    length(Iniciales, CantidadInicial),
    SiguienteId is CantidadInicial + 1,
    saturar_resolucion(Iniciales, SiguienteId, Entradas),
    member(entrada(IdVacia, [], _), Entradas),
    Certificado = certificado(Dominios, Fuentes, Entradas, IdVacia, Meta), !.

verificar_certificado(Dominios, Premisas, Meta,
        certificado(DominiosCert, Fuentes, Entradas, IdVacia, MetaCert)) :-
    ground(Dominios-Premisas-Meta-Fuentes-Entradas),
    DominiosCert == Dominios,
    MetaCert == Meta,
    validar_dominios(Dominios),
    maplist(formula_valida, Premisas),
    formula_valida(Meta),
    fuentes_cnf(Dominios, Premisas, Meta, FuentesEsperadas),
    Fuentes == FuentesEsperadas,
    verificar_conversiones(Dominios, Fuentes),
    clausulas_iniciales(Fuentes, Iniciales),
    append(Iniciales, Derivadas, Entradas),
    verificar_pasos(Derivadas, Iniciales),
    memberchk(entrada(IdVacia, [], _), Entradas),
    integer(IdVacia), !.

fuentes_cnf(Dominios, Premisas, Meta, Fuentes) :-
    fuentes_premisas(Premisas, 1, Dominios, FuentesPremisas),
    ground_formula(Dominios, neg(Meta), NegMeta),
    cnf(NegMeta, ClausulasMeta),
    append(FuentesPremisas, [fuente(meta_negada, Meta, ClausulasMeta)], Fuentes).

fuentes_premisas([], _, _, []).
fuentes_premisas([Premisa|Resto], Numero, Dominios,
        [fuente(premisa(Numero), Premisa, Clausulas)|Fuentes]) :-
    ground_formula(Dominios, Premisa, Ground),
    cnf(Ground, Clausulas),
    Siguiente is Numero + 1,
    fuentes_premisas(Resto, Siguiente, Dominios, Fuentes).

% El verificador comprueba que cada clausificacion conserve el valor de verdad
% para todas las asignaciones de sus atomos, no solo que coincida con el clausificador.
verificar_conversiones(Dominios, Fuentes) :-
    forall(member(Fuente, Fuentes), verificar_conversion(Dominios, Fuente)).

verificar_conversion(Dominios, fuente(meta_negada, Formula, Clausulas)) :-
    ground_formula(Dominios, neg(Formula), FormulaGround), !,
    verificar_equivalencia_cnf(Dominios, neg(Formula), FormulaGround, Clausulas).
verificar_conversion(Dominios, fuente(_, Formula, Clausulas)) :-
    ground_formula(Dominios, Formula, FormulaGround),
    verificar_equivalencia_cnf(Dominios, Formula, FormulaGround, Clausulas).

verificar_equivalencia_cnf(Dominios, Formula, FormulaGround, Clausulas) :-
    atomos_formula(FormulaGround, Atomos),
    forall(asignacion_booleana(Atomos, Asignacion),
        (eval_formula_dominio(Dominios, Formula, [], Asignacion, ValorFormula),
         eval_cnf(Clausulas, Asignacion, ValorClausulas),
         ValorFormula == ValorClausulas)).

eval_formula_dominio(_, prop(A), _, Interpretacion, Valor) :-
    !, memberchk(prop(A)-Actual, Interpretacion), Valor = Actual.
eval_formula_dominio(_, pred(N, Terminos), Entorno, Interpretacion, Valor) :-
    !, maplist(resolver_termino_entorno(Entorno), Terminos, Individuos),
    memberchk(pred(N, Individuos)-Actual, Interpretacion), Valor = Actual.
eval_formula_dominio(D, neg(F), E, I, V) :- !,
    eval_formula_dominio(D, F, E, I, A), negar(A, V).
eval_formula_dominio(D, conj(A, B), E, I, V) :- !,
    eval_formula_dominio(D, A, E, I, VA), eval_formula_dominio(D, B, E, I, VB),
    conj_valor(VA, VB, V).
eval_formula_dominio(D, disy(A, B), E, I, V) :- !,
    eval_formula_dominio(D, A, E, I, VA), eval_formula_dominio(D, B, E, I, VB),
    disy_valor(VA, VB, V).
eval_formula_dominio(D, implica(A, B), E, I, V) :- !,
    eval_formula_dominio(D, A, E, I, VA), eval_formula_dominio(D, B, E, I, VB),
    impl_valor(VA, VB, V).
eval_formula_dominio(D, equiv(A, B), E, I, V) :- !,
    eval_formula_dominio(D, A, E, I, VA), eval_formula_dominio(D, B, E, I, VB),
    (VA == VB -> V = verdadero ; V = falso).
eval_formula_dominio(D, forall(X, Categoria, F), E, I, V) :- !,
    miembros(D, Categoria, Individuos),
    (forall(member(Individuo, Individuos),
            eval_formula_dominio(D, F, [X-Individuo|E], I, verdadero))
    -> V = verdadero ; V = falso).
eval_formula_dominio(D, exists(X, Categoria, F), E, I, V) :- !,
    miembros(D, Categoria, Individuos),
    (member(Individuo, Individuos),
     eval_formula_dominio(D, F, [X-Individuo|E], I, verdadero)
    -> V = verdadero ; V = falso).

resolver_termino_entorno(_, Individuo, Individuo) :- atom(Individuo), !.
resolver_termino_entorno(Entorno, var(Variable), Individuo) :-
    memberchk(Variable-Individuo, Entorno).

atomos_formula(prop(A), [prop(A)]) :- !.
atomos_formula(pred(N, Args), [pred(N, Args)]) :- !.
atomos_formula(top, []) :- !.
atomos_formula(bottom, []) :- !.
atomos_formula(neg(F), Atomos) :- !, atomos_formula(F, Atomos).
atomos_formula(conj(A, B), Atomos) :- !, atomos_binarios(A, B, Atomos).
atomos_formula(disy(A, B), Atomos) :- !, atomos_binarios(A, B, Atomos).
atomos_formula(implica(A, B), Atomos) :- !, atomos_binarios(A, B, Atomos).
atomos_formula(equiv(A, B), Atomos) :- !, atomos_binarios(A, B, Atomos).

atomos_binarios(A, B, Atomos) :-
    atomos_formula(A, AA), atomos_formula(B, BB), append(AA, BB, Todos), sort(Todos, Atomos).

asignacion_booleana([], []).
asignacion_booleana([Atomo|Atomos], [Atomo-Valor|Resto]) :-
    member(Valor, [verdadero, falso]), asignacion_booleana(Atomos, Resto).

eval_formula(top, _, verdadero) :- !.
eval_formula(bottom, _, falso) :- !.
eval_formula(prop(A), I, V) :- !, memberchk(prop(A)-V, I).
eval_formula(pred(N, Args), I, V) :- !, memberchk(pred(N, Args)-V, I).
eval_formula(neg(F), I, V) :- !,
    eval_formula(F, I, A), negar(A, V).
eval_formula(conj(A, B), I, V) :- !,
    eval_formula(A, I, VA), eval_formula(B, I, VB), conj_valor(VA, VB, V).
eval_formula(disy(A, B), I, V) :- !,
    eval_formula(A, I, VA), eval_formula(B, I, VB), disy_valor(VA, VB, V).
eval_formula(implica(A, B), I, V) :- !,
    eval_formula(A, I, VA), eval_formula(B, I, VB), impl_valor(VA, VB, V).
eval_formula(equiv(A, B), I, V) :- !,
    eval_formula(A, I, VA), eval_formula(B, I, VB),
    (VA == VB -> V = verdadero ; V = falso).

eval_cnf([], _, verdadero).
eval_cnf([Clausula|Resto], I, Valor) :-
    eval_clausula(Clausula, I, ValorClausula),
    (ValorClausula == falso -> Valor = falso ; eval_cnf(Resto, I, Valor)).

eval_clausula([], _, falso).
eval_clausula([literal(Atomo, Signo)|Resto], I, Valor) :-
    memberchk(Atomo-ValorAtomo, I),
    (Signo == positivo -> ValorLiteral = ValorAtomo ; negar(ValorAtomo, ValorLiteral)),
    (ValorLiteral == verdadero -> Valor = verdadero ; eval_clausula(Resto, I, Valor)).

negar(verdadero, falso).
negar(falso, verdadero).
conj_valor(verdadero, verdadero, verdadero).
conj_valor(_, falso, falso).
conj_valor(falso, _, falso).
disy_valor(falso, falso, falso).
disy_valor(_, verdadero, verdadero).
disy_valor(verdadero, _, verdadero).
impl_valor(verdadero, falso, Valor) :- !, Valor = falso.
impl_valor(_, _, verdadero).

ground_formula(_, prop(N), prop(N)) :- !.
ground_formula(_, pred(N, Ts), pred(N, Ts)) :- !, maplist(termino_ground, Ts).
ground_formula(D, neg(F), neg(G)) :- !, ground_formula(D, F, G).
ground_formula(D, conj(A, B), conj(X, Y)) :- !,
    ground_formula(D, A, X), ground_formula(D, B, Y).
ground_formula(D, disy(A, B), disy(X, Y)) :- !,
    ground_formula(D, A, X), ground_formula(D, B, Y).
ground_formula(D, implica(A, B), implica(X, Y)) :- !,
    ground_formula(D, A, X), ground_formula(D, B, Y).
ground_formula(D, equiv(A, B), equiv(X, Y)) :- !,
    ground_formula(D, A, X), ground_formula(D, B, Y).
ground_formula(D, forall(X, C, F), G) :- !,
    miembros(D, C, Individuos),
    maplist(instancia_ground(D, X, F), Individuos, Instancias),
    lista_conjuncion(Instancias, G).
ground_formula(D, exists(X, C, F), G) :- !,
    miembros(D, C, Individuos),
    maplist(instancia_ground(D, X, F), Individuos, Instancias),
    lista_disyuncion(Instancias, G).
ground_formula(_, Formula, _) :-
    throw(error(domain_error(formula_logica_finita, Formula), _)).

instancia_ground(D, Variable, Formula, Individuo, Resultado) :-
    sustituir(Variable, Individuo, Formula, Instancia),
    ground_formula(D, Instancia, Resultado).

lista_conjuncion([], top).
lista_conjuncion([F|Fs], Resultado) :- foldl(unir_conjuncion, Fs, F, Resultado).
unir_conjuncion(F, Acumulado, conj(Acumulado, F)).

lista_disyuncion([], bottom).
lista_disyuncion([F|Fs], Resultado) :- foldl(unir_disyuncion, Fs, F, Resultado).
unir_disyuncion(F, Acumulado, disy(Acumulado, F)).

cnf(Formula, Clausulas) :-
    nnf(Formula, positiva, NNF),
    cnf_nnf(NNF, ClausulasSinOrdenar),
    sort(ClausulasSinOrdenar, Clausulas).

nnf(top, positiva, top) :- !.
nnf(top, negativa, bottom) :- !.
nnf(bottom, positiva, bottom) :- !.
nnf(bottom, negativa, top) :- !.
nnf(prop(A), positiva, literal(prop(A), positivo)) :- !.
nnf(prop(A), negativa, literal(prop(A), negativo)) :- !.
nnf(pred(N, Ts), positiva, literal(pred(N, Ts), positivo)) :- !.
nnf(pred(N, Ts), negativa, literal(pred(N, Ts), negativo)) :- !.
nnf(neg(F), Signo, NNF) :- !, invertir_signo(Signo, Invertido), nnf(F, Invertido, NNF).
nnf(conj(A, B), positiva, and(X, Y)) :- !, nnf(A, positiva, X), nnf(B, positiva, Y).
nnf(conj(A, B), negativa, or(X, Y)) :- !, nnf(A, negativa, X), nnf(B, negativa, Y).
nnf(disy(A, B), positiva, or(X, Y)) :- !, nnf(A, positiva, X), nnf(B, positiva, Y).
nnf(disy(A, B), negativa, and(X, Y)) :- !, nnf(A, negativa, X), nnf(B, negativa, Y).
nnf(implica(A, B), positiva, or(X, Y)) :- !,
    nnf(A, negativa, X), nnf(B, positiva, Y).
nnf(implica(A, B), negativa, and(X, Y)) :- !,
    nnf(A, positiva, X), nnf(B, negativa, Y).
nnf(equiv(A, B), Signo, NNF) :-
    Equivalente = conj(implica(A, B), implica(B, A)),
    nnf(Equivalente, Signo, NNF).

invertir_signo(positiva, negativa).
invertir_signo(negativa, positiva).

cnf_nnf(top, []) :- !.
cnf_nnf(bottom, [[]]) :- !.
cnf_nnf(literal(A, Signo), [[literal(A, Signo)]]) :- !.
cnf_nnf(and(A, B), Clausulas) :- !,
    cnf_nnf(A, CA), cnf_nnf(B, CB), append(CA, CB, Clausulas).
cnf_nnf(or(A, B), Clausulas) :- !,
    cnf_nnf(A, CA), cnf_nnf(B, CB), distribuir_clausulas(CA, CB, Clausulas).

distribuir_clausulas([], _, []) :- !.
distribuir_clausulas(_, [], []) :- !.
distribuir_clausulas(A, B, Resultado) :-
    findall(Clausula,
        (member(CA, A), member(CB, B), append(CA, CB, Combinada),
         normalizar_clausula(Combinada, Clausula), Clausula \= tautologia),
        Clausulas),
    sort(Clausulas, Resultado).

normalizar_clausula(Original, tautologia) :-
    member(literal(A, S), Original), signo_opuesto(S, O),
    memberchk(literal(A, O), Original), !.
normalizar_clausula(Original, Normalizada) :- sort(Original, Normalizada).

signo_opuesto(positivo, negativo).
signo_opuesto(negativo, positivo).

clausulas_iniciales(Fuentes, Entradas) :-
    clausulas_fuentes(Fuentes, 1, [], Entradas, _).

clausulas_fuentes([], Id, Entrada, Entrada, Id).
clausulas_fuentes([fuente(Origen, _, Clausulas)|Resto], Id0, Acumulado, Entradas, IdFinal) :-
    agregar_clausulas_fuente(Clausulas, Origen, 1, Id0, Acumulado, AcumuladoSiguiente, Id1),
    clausulas_fuentes(Resto, Id1, AcumuladoSiguiente, Entradas, IdFinal).

agregar_clausulas_fuente([], _, _, Id, Entrada, Entrada, Id).
agregar_clausulas_fuente([Clausula|Resto], Origen, Indice, Id0, Acumulado, Entradas, IdFinal) :-
    (   member(entrada(_, Clausula, _), Acumulado)
    ->  Id1 = Id0,
        AcumuladoSiguiente = Acumulado
    ;   Id1 is Id0 + 1,
        EntradaNueva = entrada(Id0, Clausula, fuente(Origen, Indice)),
        append(Acumulado, [EntradaNueva], AcumuladoSiguiente)
    ),
    ProximoIndice is Indice + 1,
    agregar_clausulas_fuente(Resto, Origen, ProximoIndice, Id1, AcumuladoSiguiente,
        Entradas, IdFinal).

saturar_resolucion(Entradas, _, Entradas) :-
    member(entrada(_, [], _), Entradas), !.
saturar_resolucion(Entradas, SiguienteId, Finales) :-
    (   once((nuevo_resolvente(Entradas, Clausula, Padre1, Padre2, Pivote),
              \+ member(entrada(_, Clausula, _), Entradas)))
    ->  append(Entradas,
            [entrada(SiguienteId, Clausula, resolucion(Padre1, Padre2, Pivote))], Extendidas),
        NuevoId is SiguienteId + 1,
        saturar_resolucion(Extendidas, NuevoId, Finales)
    ;   fail
    ).

nuevo_resolvente(Entradas, Resolvente, Id1, Id2, Pivote) :-
    select(entrada(Id1, C1, _), Entradas, Restantes),
    member(entrada(Id2, C2, _), Restantes),
    member(literal(Pivote, Signo), C1),
    signo_opuesto(Signo, Opuesto),
    member(literal(Pivote, Opuesto), C2),
    select(literal(Pivote, Signo), C1, Resto1),
    select(literal(Pivote, Opuesto), C2, Resto2),
    append(Resto1, Resto2, Combinada),
    normalizar_clausula(Combinada, Resolvente),
    Resolvente \= tautologia.

verificar_pasos([], _).
verificar_pasos([entrada(Id, Clausula, resolucion(Id1, Id2, Pivote))|Resto], Previas) :-
    length(Previas, Cuenta), Id is Cuenta + 1,
    memberchk(entrada(Id1, C1, _), Previas),
    memberchk(entrada(Id2, C2, _), Previas),
    resolver_clausulas(C1, C2, Pivote, Calculada),
    Calculada == Clausula,
    append(Previas, [entrada(Id, Clausula, resolucion(Id1, Id2, Pivote))], NuevasPrevias),
    verificar_pasos(Resto, NuevasPrevias).

resolver_clausulas(C1, C2, Pivote, Resolvente) :-
    member(literal(Pivote, Signo), C1), signo_opuesto(Signo, Opuesto),
    member(literal(Pivote, Opuesto), C2),
    select(literal(Pivote, Signo), C1, Resto1),
    select(literal(Pivote, Opuesto), C2, Resto2),
    append(Resto1, Resto2, Combinada),
    normalizar_clausula(Combinada, Resolvente), Resolvente \= tautologia.

imprimir_certificado(certificado(_, Fuentes, Entradas, IdVacia, Meta)) :-
    imprimir_fuentes(Fuentes),
    nl, writeln("Clausulas y resoluciones:"),
    imprimir_resoluciones(Entradas),
    format("Contradiccion: se obtuvo la clausula vacia en R~d.~n", [IdVacia]),
    formato_formula(Meta, TextoMeta),
    format("Por reduccion al absurdo (RI9a), se concluye: ~s.~n", [TextoMeta]).

imprimir_fuentes([]).
imprimir_fuentes([fuente(Origen, Formula, _Clausulas)|Resto]) :-
    texto_origen(Origen, Nombre), formato_formula(Formula, Texto),
    format("~n~s: ~s~n", [Nombre, Texto]),
    writeln("  Se transforma a su forma clausular equivalente."),
    imprimir_fuentes(Resto).

texto_origen(premisa(N), Texto) :- format(string(Texto), "premisa ~d", [N]).
texto_origen(meta_negada, "Suposicion temporal: negacion de la meta").

imprimir_resoluciones([]).
imprimir_resoluciones([entrada(Id, Clausula, fuente(Origen,Indice))|Resto]) :-
    texto_origen(Origen, Nombre),
    format("R~d (clausula ~d de ~s): ", [Id, Indice, Nombre]),
    imprimir_clausula(Clausula), imprimir_resoluciones(Resto).
imprimir_resoluciones([entrada(Id, Clausula, resolucion(Id1, Id2, Pivote))|Resto]) :-
    format("R~d: ", [Id]), imprimir_clausula(Clausula), texto_atomo(Pivote, PivoteTexto),
    format("   Resolucion de R~d y R~d sobre ~s.~n", [Id1, Id2, PivoteTexto]),
    imprimir_resoluciones(Resto).

imprimir_clausula_numerada(Id, Clausula) :-
    format("R~d: ", [Id]), imprimir_clausula(Clausula).

imprimir_clausula([]) :- !, writeln("FALSO").
imprimir_clausula(Clausula) :-
    findall(Texto,
        (member(literal(Atomo, Signo), Clausula), texto_atomo(Atomo, Base),
         (Signo == positivo -> Texto = Base ; string_concat("no ", Base, Texto))),
        Textos),
    atomic_list_concat(Textos, " o ", TextoClausula), writeln(TextoClausula).

formato_formula(prop(N), Texto) :- atom_string(N, Texto).
formato_formula(pred(N, Ts), Texto) :-
    atom_string(N, Nombre), maplist(texto_termino, Ts, Argumentos),
    atomic_list_concat(Argumentos, ", ", Args), format(string(Texto), "~s(~w)", [Nombre, Args]).
formato_formula(neg(F), Texto) :- formato_formula(F, T), string_concat("no ", T, Texto).
formato_formula(conj(A,B), Texto) :- formato_binaria(A, "y", B, Texto).
formato_formula(disy(A,B), Texto) :- formato_binaria(A, "o", B, Texto).
formato_formula(implica(A,B), Texto) :- formato_binaria(A, "implica", B, Texto).
formato_formula(equiv(A,B), Texto) :- formato_binaria(A, "si_y_solo_si", B, Texto).
formato_formula(forall(X,C,F), Texto) :- formato_formula(F,T), atom_string(X,Xs), atom_string(C,Cs), format(string(Texto), "para todo ~s en ~s: ~s", [Xs,Cs,T]).
formato_formula(exists(X,C,F), Texto) :- formato_formula(F,T), atom_string(X,Xs), atom_string(C,Cs), format(string(Texto), "existe ~s en ~s: ~s", [Xs,Cs,T]).
formato_formula(top, "verdadero").
formato_formula(bottom, "falso").

formato_binaria(A, O, B, Texto) :- formato_formula(A,TA), formato_formula(B,TB), format(string(Texto), "(~s ~s ~s)", [TA,O,TB]).
texto_atomo(prop(N), T) :- atom_string(N,T).
texto_atomo(pred(N,Ts), T) :- formato_formula(pred(N,Ts),T).
texto_termino(var(X), T) :- atom_string(X,T).
texto_termino(X, T) :- atom_string(X,T).

termino_ground(A) :- atom(A).
termino_ground(var(X)) :- atom(X).

validar_dominios(Dominios) :-
    must_be(list, Dominios),
    forall(member(C-Inds, Dominios),
        (must_be(atom, C), must_be(list, Inds), maplist(must_be(atom), Inds),
         sort(Inds, Unicos), same_length(Inds, Unicos))),
    findall(Categoria, member(Categoria-_, Dominios), Categorias),
    sort(Categorias, CategoriasUnicas), same_length(Categorias, CategoriasUnicas).

miembros(Dominios, Categoria, Individuos) :-
    (memberchk(Categoria-Individuos, Dominios) -> true
    ; throw(error(existence_error(domain, Categoria), _))).

formula_valida(Formula) :- formula_cerrada([], Formula).

formula_cerrada(_, prop(N)) :- atom(N).
formula_cerrada(Variables, pred(N, Ts)) :- atom(N), maplist(termino_valido(Variables), Ts).
formula_cerrada(V, neg(F)) :- formula_cerrada(V, F).
formula_cerrada(V, conj(A,B)) :- formula_cerrada(V,A), formula_cerrada(V,B).
formula_cerrada(V, disy(A,B)) :- formula_cerrada(V,A), formula_cerrada(V,B).
formula_cerrada(V, implica(A,B)) :- formula_cerrada(V,A), formula_cerrada(V,B).
formula_cerrada(V, equiv(A,B)) :- formula_cerrada(V,A), formula_cerrada(V,B).
formula_cerrada(V, forall(X,C,F)) :- atom(X), atom(C), formula_cerrada([X|V],F).
formula_cerrada(V, exists(X,C,F)) :- atom(X), atom(C), formula_cerrada([X|V],F).

termino_valido(_, Termino) :- atom(Termino).
termino_valido(Variables, var(X)) :- atom(X), memberchk(X, Variables).

sustituir(V, I, F, R) :- sustituir_formula(V,I,[],F,R).
sustituir_formula(V,I,L,pred(N,Ts),pred(N,Rs)) :- !, maplist(sustituir_termino(V,I,L),Ts,Rs).
sustituir_formula(_,_,_,prop(N),prop(N)) :- !.
sustituir_formula(V,I,L,neg(F),neg(R)) :- !, sustituir_formula(V,I,L,F,R).
sustituir_formula(V,I,L,conj(A,B),conj(X,Y)) :- !, sustituir_formula(V,I,L,A,X), sustituir_formula(V,I,L,B,Y).
sustituir_formula(V,I,L,disy(A,B),disy(X,Y)) :- !, sustituir_formula(V,I,L,A,X), sustituir_formula(V,I,L,B,Y).
sustituir_formula(V,I,L,implica(A,B),implica(X,Y)) :- !, sustituir_formula(V,I,L,A,X), sustituir_formula(V,I,L,B,Y).
sustituir_formula(V,I,L,equiv(A,B),equiv(X,Y)) :- !, sustituir_formula(V,I,L,A,X), sustituir_formula(V,I,L,B,Y).
sustituir_formula(V,I,L,forall(X,C,F),forall(X,C,R)) :- !, sustituir_formula(V,I,[X|L],F,R).
sustituir_formula(V,I,L,exists(X,C,F),exists(X,C,R)) :- !, sustituir_formula(V,I,[X|L],F,R).
sustituir_termino(V,I,L,var(X),R) :- (X==V,\+memberchk(X,L)->R=I;R=var(X)),!.
sustituir_termino(_,_,_,T,T).
