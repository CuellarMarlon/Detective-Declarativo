# Casos de prueba y expedientes

Este documento reúne los casos preparados para introducir y probar Detective Declarativo. Los bloques de formato se rellenan en los campos separados de la aplicación; no son archivos JSON importables directamente.

## Expedientes complejos del inspector Craig

### 1. El último minuto del Observatorio Nébula

#### El expediente

A las 23:59, durante una recepción en el Observatorio Nébula, las luces se apagaron durante sesenta segundos. Cuando regresaron, el **Atlas de las Estrellas Muertas**, un manuscrito con anotaciones irreemplazables, había desaparecido de una cámara sellada. La vitrina estaba intacta: alguien la había abierto con el mecanismo de emergencia y había vuelto a cerrarla.

Craig reúne a cinco personas. Ada es la directora científica; Bruno, el responsable de seguridad; Clara, la restauradora; e Inés y Mateo trabajan en el archivo. Las cámaras demuestran que Ada, Bruno y Clara fueron las únicas personas que pudieron abrir la vitrina. Esto no excluye que alguien más ayudara desde fuera de la cámara.

La investigación establece los siguientes hechos:

1. Al menos una de las tres personas que podían abrir la vitrina la abrió durante el apagón.
2. Cualquier persona que la abrió había entrado en la cámara; cualquier persona que entró utilizó una credencial activa.
3. Las credenciales de Ada y Bruno estaban desactivadas durante todo el apagón.
4. Si Clara abrió la vitrina, falsificó el registro de acceso o recibió ayuda de Inés. Pudo hacer ambas cosas.
5. Clara no falsificó el registro de acceso.
6. Si Inés ayudó a Clara, utilizó una clave de emergencia. Solo podía utilizarla si Mateo le había entregado el sobre sellado que la contenía.
7. Si Mateo entregó el sobre, entonces sabía que se preparaba la sustracción. Si Inés utilizó la clave, también sabía que se preparaba la sustracción.
8. Nadie que supiera de antemano lo que se preparaba puede ser considerado ajeno al plan.
9. Mateo no abrió la vitrina. Esto es compatible con que participara desde el archivo.

#### Formato del sistema

`ayudo(x, z)` significa que `x` ayudó a `z`; `entrego(x, z)` significa que `x` entregó el sobre a `z`.

```text
Individuos: ada,bruno,clara,ines,mateo
Categorías: autor=ada,bruno,clara; informados=ines,mateo
Predicados: abrio/1,entro/1,credencial/1,falsifico/1,ayudo/2,clave/1,entrego/2,sabia/1,ajeno/1

Premisas:
existe x en autor: abrio(x)
para todo x en autor: (abrio(x) implica entro(x))
para todo x en autor: (entro(x) implica credencial(x))
no credencial(ada)
no credencial(bruno)
abrio(clara) implica (falsifico(clara) o ayudo(ines, clara))
no falsifico(clara)
ayudo(ines, clara) implica clave(ines)
clave(ines) implica entrego(mateo, ines)
entrego(mateo, ines) implica sabia(mateo)
clave(ines) implica sabia(ines)
para todo x en informados: (sabia(x) implica no ajeno(x))
no abrio(mateo)

Objetivos:
buscar x en autor: abrio(x)
buscar x en autor: entro(x)
demostrar: ayudo(ines, clara)
demostrar: clave(ines)
demostrar: entrego(mateo, ines)
demostrar: sabia(ines) y sabia(mateo)
demostrar: no ajeno(ines) y no ajeno(mateo)
posibilidad: falsifico(ada)
demostrar: no abrio(mateo)
```

#### Resultado esperado

Clara abrió la vitrina y entró. Ada y Bruno no entraron ni la abrieron. Como Clara no falsificó el registro, Inés la ayudó. De esa ayuda se deducen el uso de la clave, la entrega del sobre por Mateo, el conocimiento previo de Inés y Mateo y que ninguno de los dos era ajeno al plan. Mateo no abrió la vitrina. Es posible que Ada falsificara el registro.

### 2. El manuscrito del expreso de medianoche

#### El expediente

El expreso de medianoche cruzaba un puente cuando desapareció un manuscrito de su vagón postal. El jefe de tren cerró las puertas y Craig, que viajaba a bordo, encontró un sello roto y una nota: «El paquete solo viaja con quien no figura en la lista».

Las únicas personas que pudieron retirar el paquete del vagón fueron Elena, Hugo y Vera. En el tren también iban Nora, operadora del telégrafo, y Simón, revisor del siguiente vagón. La investigación no considera que retirar el paquete y organizar la huida sean necesariamente la misma acción.

Craig reconstruye lo siguiente:

1. Al menos una de las tres personas que podían retirar el paquete lo retiró.
2. Quien retiró el paquete tuvo acceso al vagón postal; quien tuvo acceso poseía un pase válido.
3. Los pases de Elena y Hugo fueron anulados antes del robo.
4. Si Vera retiró el paquete, entregó un mensaje a Nora o utilizó una llave maestra; pudo hacer ambas cosas.
5. Vera no utilizó una llave maestra.
6. Si Nora recibió un mensaje de Vera, transmitió una señal. Una señal transmitida significa que Simón recibió el aviso.
7. Si Simón recibió el aviso, preparó la salida en la siguiente estación. Si preparó la salida, tenía conocimiento del plan.
8. Si Vera retiró el paquete, conoce el plan. No hay datos que permitan afirmar que Nora conocía el significado de su señal.

#### Formato del sistema

`mensaje(x, z)` significa que `x` entregó un mensaje a `z`.

```text
Individuos: elena,hugo,vera,nora,simon
Categorías: sospechoso=elena,hugo,vera
Predicados: retiro/1,acceso/1,pase/1,llave/1,mensaje/2,senal/1,aviso/1,salida/1,conoce/1

Premisas:
existe x en sospechoso: retiro(x)
para todo x en sospechoso: (retiro(x) implica acceso(x))
para todo x en sospechoso: (acceso(x) implica pase(x))
no pase(elena)
no pase(hugo)
retiro(vera) implica (mensaje(vera, nora) o llave(vera))
no llave(vera)
mensaje(vera, nora) implica senal(nora)
senal(nora) implica aviso(simon)
aviso(simon) implica salida(simon)
salida(simon) implica conoce(simon)
retiro(vera) implica conoce(vera)

Objetivos:
buscar x en sospechoso: retiro(x)
buscar x en sospechoso: acceso(x)
demostrar: mensaje(vera, nora)
demostrar: senal(nora) y aviso(simon)
demostrar: salida(simon)
demostrar: conoce(vera) y conoce(simon)
demostrar: conoce(nora)
posibilidad: conoce(nora)
posibilidad: no conoce(nora)
```

#### Resultado esperado

Vera retiró el paquete y tuvo acceso. Elena y Hugo no tuvieron acceso ni retiraron el paquete. Vera entregó el mensaje a Nora; la señal llevó al aviso a Simón y a la preparación de la salida. Vera y Simón conocían el plan. El conocimiento de Nora queda indeterminado: tanto que conociera el plan como que lo desconociera son posibilidades compatibles con los hechos.

## Problemas de lógica

Los expedientes complejos del inspector Craig aparecen al comienzo de este mismo documento.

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
para todo x en persona: para todo z en persona: (vinculo(x, z) implica vinculo(z, x))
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
para todo x en persona: existe z en persona: confiaEn(x, z)

Objetivo:
demostrar: existe z en persona: para todo x en persona: confiaEn(x, z)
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

# Nuevos expedientes para el inspector Craig

Los siguientes bloques agrupan los valores que se introducen **por separado** en los campos del sistema: no son archivos que puedan importarse copiando el bloque completo. Cada línea de premisa u objetivo se introduce individualmente. Las proposiciones representan culpabilidad salvo que se indique otro significado; `o` incluye la posibilidad de que ambas alternativas sean verdaderas. En los casos de predicados, las categorías enumeran todos los individuos relevantes para cada cuantificador.

Los resultados esperados sirven para comprobar los casos y contienen pistas de la solución.

## 6. El escaparate vacío

### Lenguaje natural

Cuando Craig llegó a la tienda, solo quedaba el círculo de polvo donde había descansado una joya. Las cámaras confirmaron que, durante el robo, los únicos visitantes fueron A, B y C. Se sabe que al menos uno de ellos participó.

- Si A es culpable, tuvo exactamente un cómplice entre B y C.
- Si B es inocente, C también lo es.
- Si C es inocente, B también lo es.

¿Quiénes participaron y quién quedó libre de sospecha?

### Formato del sistema

```text
Proposiciones: A,B,C

Premisas:
A o B o C
A implica ((B y no C) o (no B y C))
no B implica no C
no C implica no B

Objetivos:
demostrar: no A
demostrar: B
demostrar: C
```

**Resultado esperado:** A es inocente; B y C son culpables. Sin la premisa de que alguien participó, también sería posible que los tres fueran inocentes.

## 7. Las confesiones de la isla

### Lenguaje natural

Un crimen sacude una isla habitada únicamente por A, B y C. Cada habitante es caballero, y siempre dice la verdad, o truhán, y siempre miente. Craig escucha dos declaraciones:

- A: «No soy inocente ni caballero».
- B: «Si C es inocente, A y yo somos caballeros».

Además, Craig confirma que solo los truhanes pueden ser culpables, que al menos un habitante es culpable y que B es culpable si A y C son truhanes. ¿Quiénes son culpables y quiénes son caballeros?

### Formato del sistema

`KA`, `KB` y `KC` significan que A, B y C son caballeros; `A`, `B` y `C` indican culpabilidad.

```text
Proposiciones: KA,KB,KC,A,B,C

Premisas:
KA si_y_solo_si (A y no KA)
KB si_y_solo_si (no C implica (KA y KB))
A implica no KA
B implica no KB
C implica no KC
A o B o C
(no KA y no KC) implica B

Objetivos:
demostrar: no A
demostrar: B
demostrar: no C
demostrar: no KA
demostrar: no KB
demostrar: KC
```

**Resultado esperado:** A y C son inocentes; B es culpable. A y B son truhanes, pero no se puede determinar si C es caballero o truhán. La declaración de A obliga a que sea truhán e inocente. Si C fuera culpable, sería truhán y el último indicio haría culpable a B; entonces B también sería truhán, aunque su declaración sería verdadera. Por tanto C es inocente y, como debe haber algún culpable, B lo es.

## 8. El monasterio de las tres puertas

### Lenguaje natural

En un monasterio de la isla hay tres puertas: oro, mármol y madera. Cada una conduce al tesoro o a una trampa mortal. Un impostor, que siempre miente, ha ocupado el lugar de exactamente uno de los tres sacerdotes A, B y C; los otros dos son caballeros y siempre dicen la verdad.

- A: «Si la puerta de mármol conduce al tesoro, la de oro también».
- B: «La puerta de oro conduce al tesoro».
- C: «La puerta de madera conduce a una trampa».

Craig descubre que la puerta de mármol conduce al tesoro y que, si la de oro es una trampa, también lo es la de madera. ¿Quién es el impostor? ¿Qué puertas conducen al tesoro?

### Formato del sistema

`KA`, `KB` y `KC` indican que el sacerdote correspondiente es caballero. `O`, `M` y `L` indican que las puertas de oro, mármol y madera conducen al tesoro.

```text
Proposiciones: KA,KB,KC,O,M,L

Premisas:
KA si_y_solo_si (M implica O)
KB si_y_solo_si O
KC si_y_solo_si no L
(no KA y KB y KC) o (KA y no KB y KC) o (KA y KB y no KC)
M
no O implica no L

Objetivos:
demostrar: KA
demostrar: KB
demostrar: no KC
demostrar: O
demostrar: M
demostrar: L
```

**Resultado esperado:** C es el impostor y las tres puertas conducen al tesoro. Si oro fuera una trampa, tanto A como B mentirían, contradiciendo que solo hay un impostor.

## 9. El último concierto del autómata

### Lenguaje natural

Durante un concierto, el autómata del teatro dejó de tocar exactamente cuando desapareció una partitura. Craig sospecha de la directora Alba, el ilusionista Bruno y la mecánica Clara. Sabe que al menos uno intervino y que:

- Si Alba participó, Bruno también participó.
- Si Bruno participó, Clara también participó.
- Si Clara participó, Alba no participó.
- Si Alba no participó, Bruno o Clara participó.
- Si Bruno no participó, Clara tampoco participó.

¿Quién robó la partitura? ¿Es posible que los tres hayan actuado juntos?

### Formato del sistema

```text
Proposiciones: A,B,C

Premisas:
A o B o C
A implica B
B implica C
C implica no A
no A implica (B o C)
no B implica no C

Objetivos:
demostrar: no A
demostrar: B
demostrar: C
posibilidad: A y B y C
```

**Resultado esperado:** Alba es inocente; Bruno y Clara participaron. No es posible que los tres hayan actuado juntos.

## 10. El camión de la joyería

### Lenguaje natural

Una joyería fue vaciada antes del amanecer. Los involucrados escaparon en un camión conducido por uno de ellos. Los únicos que pudieron estar involucrados fueron A, B y C. C jamás participa en un crimen sin A y B no sabe conducir. En esta investigación, todo conductor sabe conducir y quien condujo el camión participó en el robo. ¿Participó A?

### Formato del sistema

Los individuos declarados son los únicos candidatos a conductor; `condujo` se refiere al camión de la huida y `participo` al robo.

```text
Individuos: a,b,c
Categorías: sospechoso=a,b,c
Predicados: condujo/1,sabeConducir/1,participo/1

Premisas:
existe x en sospechoso: condujo(x)
para todo x en sospechoso: (condujo(x) implica participo(x))
para todo x en sospechoso: (condujo(x) implica sabeConducir(x))
participo(c) implica participo(a)
no sabeConducir(b)

Objetivos:
demostrar: participo(a)
buscar x en sospechoso: participo(x)
```

**Resultado esperado:** A participó. B no pudo conducir; si condujo A, participó A, y si condujo C, la participación de C implica la de A. La participación de B y C queda indeterminada.

## 11. La llave de la biblioteca cerrada

### Lenguaje natural

Un manuscrito desapareció de una biblioteca cerrada por dentro. Los únicos posibles visitantes aquella noche fueron Ana, Bruno y Clara; los únicos posibles dueños de las llaves usadas fueron esos mismos tres. Al menos uno entró. Toda persona que entró utilizó la llave de alguno de ellos, y todo dueño cuya llave se utilizó dejó su huella en la vitrina. No hay huellas de Ana ni de Bruno. Los registros confirman que ninguno de los dos entró.

¿Quién entró? ¿De quién era alguna de las llaves utilizadas?

### Formato del sistema

`usoLlave(x, y)` significa que `x` utilizó una llave de `y`.

```text
Individuos: ana,bruno,clara
Categorías: persona=ana,bruno,clara
Predicados: entro/1,usoLlave/2,huella/1

Premisas:
existe x en persona: entro(x)
para todo x en persona: (entro(x) implica existe z en persona: usoLlave(x, z))
para todo x en persona: para todo z en persona: (usoLlave(x, z) implica huella(z))
no huella(ana)
no huella(bruno)
no entro(ana)
no entro(bruno)

Objetivos:
buscar x en persona: entro(x)
demostrar: usoLlave(clara, clara)
demostrar: huella(clara)
```

**Resultado esperado:** Clara fue la única de los tres que entró y utilizó una llave suya; su huella estaba en la vitrina. La propiedad `usoLlave(clara, clara)` permite que alguien use su propia llave.

## 12. El mensaje bajo la lluvia

### Lenguaje natural

Tres agentes —Ana, Bruno y Clara— recibieron instrucciones antes de que desapareciera un expediente. Cada uno entregó un mensaje a por lo menos uno de los tres; pudieron enviárselo a sí mismos. Todo destinatario de un mensaje quedó registrado por la cámara del pasillo. La cámara no registró ni a Ana ni a Bruno.

¿Existe alguien que recibió mensajes de todos? ¿Quién fue? ¿Qué puede saberse de las grabaciones?

### Formato del sistema

`envio(x, y)` significa que `x` envió un mensaje a `y`.

```text
Individuos: ana,bruno,clara
Categorías: agente=ana,bruno,clara
Predicados: envio/2,registrado/1

Premisas:
para todo x en agente: existe z en agente: envio(x, z)
para todo x en agente: para todo z en agente: (envio(x, z) implica registrado(z))
no registrado(ana)
no registrado(bruno)

Objetivos:
demostrar: existe z en agente: para todo x en agente: envio(x, z)
demostrar: para todo x en agente: envio(x, clara)
buscar x en agente: registrado(x)
```

**Resultado esperado:** todos enviaron un mensaje a Clara. Clara aparece en la grabación; Ana y Bruno no. La conclusión depende de que las tres agentes agotan los posibles destinatarios.

## 13. La caja del tren nocturno

### Lenguaje natural

En el tren nocturno desapareció una caja. Solo viajaban en el vagón tres sospechosos: Ada, Beto y Ciro. Al menos uno abrió la caja. Todo aquel que la abrió recibió ayuda de alguno de los tres, y todo ayudante conocía la combinación. Ada y Beto no conocían la combinación. Además, Ciro no ayudó a nadie que fuera inocente y Ciro no abrió la caja.

¿Quién ayudó? ¿Quién abrió la caja? ¿Puede saberse cuál de los otros dos la abrió?

### Formato del sistema

`ayudo(x, y)` significa que `x` ayudó a `y`.

```text
Individuos: ada,beto,ciro
Categorías: persona=ada,beto,ciro
Predicados: abrio/1,ayudo/2,conocia/1

Premisas:
existe x en persona: abrio(x)
para todo x en persona: (abrio(x) implica existe z en persona: ayudo(z, x))
para todo x en persona: para todo z en persona: (ayudo(x, z) implica conocia(x))
no conocia(ada)
no conocia(beto)
para todo x en persona: (ayudo(ciro, x) implica abrio(x))
no abrio(ciro)

Objetivos:
demostrar: conocia(ciro)
demostrar: existe x en persona: ayudo(ciro, x)
buscar x en persona: abrio(x)
posibilidad: abrio(ada) y abrio(beto)
```

**Resultado esperado:** Ciro conocía la combinación y ayudó al menos a uno de los otros dos. No abrió la caja; para Ada y Beto, individualmente, la apertura es indeterminada. Es posible que ambos la abrieran.

## 14. El retrato que cambió de pared

### Lenguaje natural

En una galería, un retrato apareció en otra sala después del cierre. Las únicas personas con acceso eran Inés, Leo y Mara. Al menos una movió el retrato. Cada persona que lo movió desactivó la alarma o recibió ayuda de alguien que la desactivó. Todos los que desactivaron la alarma tenían una tarjeta; Inés y Leo no tenían tarjeta. Mara tampoco movió el retrato.

¿Quién desactivó la alarma? ¿Puede determinarse quién movió el retrato?

### Formato del sistema

`ayudo(x, y)` significa que `x` ayudó a `y`.

```text
Individuos: ines,leo,mara
Categorías: persona=ines,leo,mara
Predicados: movio/1,desactivo/1,tarjeta/1,ayudo/2

Premisas:
existe x en persona: movio(x)
para todo x en persona: (movio(x) implica (desactivo(x) o existe z en persona: (ayudo(z, x) y desactivo(z))))
para todo x en persona: (desactivo(x) implica tarjeta(x))
no tarjeta(ines)
no tarjeta(leo)
no movio(mara)

Objetivos:
buscar x en persona: desactivo(x)
buscar x en persona: movio(x)
demostrar: existe x en persona: (movio(x) y ayudo(mara, x))
```

**Resultado esperado:** Mara desactivó la alarma y ayudó al menos a una persona que movió el retrato. Mara no lo movió; no se puede determinar individualmente si lo movieron Inés o Leo.
