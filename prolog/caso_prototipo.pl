% Sospechosos del caso                                                                                                                                                                   
sospechoso(ana).
sospechoso(bruno).              
sospechoso(clara).

% Personas con acceso al laboratorio
tiene_acceso(ana, laboratorio).
tiene_acceso(bruno, laboratorio).
tiene_acceso(clara, laboratorio).

% Presencia documentada en el laboratorio
% Los horarios se representan como horas y minutos: 2020 = 20:20.
presencia(ana, laboratorio, 2020, 2035).

% El prototipo estaba a las 20:00 y faltaba a las 20:50.
intervalo_desaparicion(2000, 2050).

% Una persona tuvo oportunidad si tenía acceso y su presencia coincide con el intervalo en el que desapareció el prototipo.
tuvo_oportunidad(Persona) :-
    sospechoso(Persona),
    tiene_acceso(Persona, laboratorio),
    presencia(Persona, laboratorio, Entrada, Salida),
    intervalo_desaparicion(Inicio, Fin),
    Entrada =< Fin,
    Salida >= Inicio.

% Muestra cada persona que cumple la regla de oportunidad.
mostrar_personas_con_oportunidad :-
    forall(tuvo_oportunidad(Persona), writeln(Persona)).

% Testimonio y registro de salida del edificio.
declara_salida(clara, 2000).
registro_salida(clara, 2100).

% Las dos fuentes indican horas distintas para la misma salida.
contradiccion_salida(Persona, HoraDeclarada, HoraRegistrada) :-
    declara_salida(Persona, HoraDeclarada),
    registro_salida(Persona, HoraRegistrada),
    HoraDeclarada =\= HoraRegistrada.

mostrar_contradicciones :-
    forall(contradiccion_salida(Persona, Declarada, Registrada),
           format('~w declaro salir a las ~d; el registro indica las ~d.~n',
                  [Persona, Declarada, Registrada])).

explicar_oportunidades :-
    forall((tuvo_oportunidad(Persona),
            presencia(Persona, laboratorio, Entrada, Salida),
            intervalo_desaparicion(Inicio, Fin)),
           format('~w tenia acceso y estuvo en el laboratorio de ~d a ~d; el intervalo de desaparicion es de ~d a ~d.~n',
                  [Persona, Entrada, Salida, Inicio, Fin])).
