# Dos expedientes para el inspector Craig

Cada expediente incluye una historia, las declaraciones y fórmulas que se introducen por separado en el sistema, y una guía de resultados esperados. Los bloques agrupan los campos para facilitar su lectura: no son archivos JSON importables. Las categorías indican exactamente qué individuos recorren los cuantificadores. En las relaciones, el orden de los argumentos importa.

## 1. El último minuto del Observatorio Nébula

### El expediente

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

**Preguntas de Craig**

- ¿Quién abrió la vitrina? ¿Quiénes, entre los tres posibles autores, entraron en la cámara?
- ¿Se puede identificar a alguien que ayudó a quien abrió la vitrina?
- ¿Qué ocurrió con la clave y el sobre? ¿Quiénes conocían el plan y quiénes no eran ajenos a él?
- ¿Es posible que Ada falsificara el registro? ¿Se puede concluir que Mateo abrió la vitrina?

### Formato del sistema

`ayudo(x, z)` significa que `x` ayudó a `z`; `entrego(x, z)` significa que `x` entregó el sobre a `z`. La categoría `autor` contiene exactamente a las personas que pudieron abrir la vitrina; `informados` reúne a Inés y Mateo.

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

La regla sobre quienes conocen el plan se aplica en el formato a Inés y Mateo, que son las personas sobre las que se pregunta; el relato enuncia una regla más general.

### Resultados esperados y ruta de deducción

Clara abrió la vitrina y entró; Ada y Bruno no entraron ni la abrieron. Como Clara no falsificó el registro, Inés la ayudó. De esa ayuda se deducen el uso de la clave, la entrega del sobre por Mateo, el conocimiento previo de Inés y Mateo y que ninguno de los dos era ajeno al plan. Mateo no abrió la vitrina. Es posible que Ada falsificara el registro: no se ha afirmado que solo quienes entraron pudieran hacerlo.

## 2. El manuscrito del expreso de medianoche

### El expediente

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

**Preguntas de Craig**

- ¿Quién retiró el paquete? ¿Qué sospechosos tuvieron acceso al vagón?
- ¿Se puede seguir el recorrido del mensaje hasta la preparación de la salida?
- ¿Quiénes conocían el plan? ¿Se puede demostrar que Nora lo conocía?
- ¿Es posible tanto que Nora conociera el plan como que lo desconociera?

### Formato del sistema

`mensaje(x, z)` significa que `x` entregó un mensaje a `z`. La categoría `sospechoso` agota los posibles autores de la retirada; los cinco personajes están declarados como individuos.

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

### Resultados esperados y ruta de deducción

Vera retiró el paquete y tuvo acceso; Elena y Hugo no tuvieron acceso ni retiraron el paquete. Como Vera no utilizó una llave maestra, entregó el mensaje a Nora. La señal de Nora lleva al aviso a Simón y a la preparación de la salida. Vera y Simón conocían el plan. El conocimiento de Nora queda indeterminado: transmitir una señal no implica por sí solo conocer su significado. Tanto que conociera el plan como que lo desconociera son posibilidades compatibles con los hechos.
