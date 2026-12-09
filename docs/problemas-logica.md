# 1. Nobles y cazadores

## Lenguaje natural

En una isla, los nobles siempre dicen la verdad y los cazadores siempre mienten. A dice una de estas dos cosas: «Soy noble» o «Soy cazador». B afirma que A dijo «Soy cazador» y luego afirma que C es cazador. C afirma que A es noble. ¿Qué tipo es cada habitante?

## Formato del sistema

```text
Proposiciones: NA, NB, NC, S

Premisas:
NA si_y_solo_si ((S y no NA) o (no S y NA))
NB si_y_solo_si S
NB si_y_solo_si no NC
NC si_y_solo_si NA

Objetivos:
demostrar: NA
demostrar: NB
demostrar: NC
```

# 2. Holmes y Watson: el canguro y el zoológico

## Lenguaje natural

Holmes y Watson no han estado en Australia. Una persona solo podría haber visto un canguro si estuvo en Australia o fue a un zoológico. Watson no ha visto canguros, pero Holmes sí. Demuestra que Holmes estuvo en un zoológico.

## Formato del sistema

```text
Individuos: holmes, watson
Categorías: persona=holmes,watson
Predicados: vioCanguro/1,visitoAustralia/1,visitoZoo/1

Premisas:
no visitoAustralia(holmes)
no visitoAustralia(watson)
para todo x en persona: vioCanguro(x) implica (visitoAustralia(x) o visitoZoo(x))
no vioCanguro(watson)
vioCanguro(holmes)

Objetivo:
demostrar: visitoZoo(holmes)
```

# 3. La red de sospechosos

## Lenguaje natural

En la red de contactos de una investigación, los vínculos son simétricos: si una persona está vinculada con otra, la segunda también lo está con la primera. Ana está vinculada con Bruno y con Clara. Demuestra que existe alguien con quien tanto Bruno como Clara están vinculados.

## Formato del sistema

```text
Individuos: ana,bruno,clara
Categorías: persona=ana,bruno,clara
Predicados: vinculo/2

Premisas:
para todo x en persona: para todo y en persona: (vinculo(x, y) implica vinculo(y, x))
vinculo(ana, bruno)
vinculo(ana, clara)

Objetivo:
demostrar: existe u en persona: (vinculo(bruno, u) y vinculo(clara, u))
```

# 4. ¿Todos confían en alguien o en la misma persona?

## Lenguaje natural

En un grupo, cada sospechoso confía en alguien. ¿Se deduce que hay una persona concreta en quien confían todos?

## Formato del sistema

```text
Individuos: ana,bruno,clara
Categorías: persona=ana,bruno,clara
Predicados: confiaEn/2

Premisas:
para todo x en persona: existe y en persona: confiaEn(x, y)

Objetivo:
demostrar: existe y en persona: para todo x en persona: confiaEn(x, y)
```

# 5. Los siete sospechosos de Craig

## Lenguaje natural

Hay siete sospechosos: A, B, C, D, E, F y G. Se establecieron estos hechos: si E y F son inocentes, entonces C o D es inocente; B solo pudo cometer el robo con ayuda de A y C; y F necesitaba a G y E para cometer el crimen. Demuestra que, si no es cierto que E y A sean ambos culpables, entonces tampoco es cierto que B y D sean ambos culpables.

## Formato del sistema

```text
Proposiciones: A,B,C,D,E,F,G

Premisas:
(no E y no F) implica (no C o no D)
B implica (A y C)
F implica (G y E)

Objetivo:
demostrar: no (E y A) implica no (B y D)
```
