# Detective Declarativo

Detective Declarativo es un proyecto de programación declarativa para resolver problemas de lógica matemática, inspirado en los acertijos del inspector Craig.

La idea es que el usuario introduzca las premisas de un caso y una o varias preguntas. El sistema analizará la información y explicará sus respuestas con demostraciones o contraejemplos. Podrá trabajar tanto con lógica proposicional como con lógica de predicados.

La aplicación se desarrolla con **Haskell y Prolog** y tiene una interfaz de terminal. Permite explorar ejemplos introductorios y una biblioteca de cinco problemas avanzados, crear casos propios, y guardar o volver a abrir casos en JSON dentro de `casos/`.

## Documentación

- [Definición del proyecto](docs/definicion-del-proyecto.md): objetivos, alcance, funcionamiento, ejemplos y decisiones tomadas.
- [Plan de trabajo](docs/plan-de-trabajo.md): etapas de desarrollo y resultados esperados.
- [Lenguaje de los casos](docs/lenguaje-de-casos.md): fórmulas, declaraciones, objetivos y ejemplos previstos.
- [Cálculo de demostración](docs/calculo-de-demostracion.md): alcance lógico, reglas, certificados y criterio para garantizar pruebas.

## Estado actual

El repositorio conserva el prototipo anterior sobre un caso fijo de desaparición. También contiene lectores y validadores de fórmulas y casos en Haskell, motores de modelos finitos, un demostrador completo por resolución con certificados verificados y una terminal para consultar ejemplos o crear, guardar y abrir casos. La búsqueda por reglas de inferencia se mantiene como ruta rápida; la resolución certificada cubre los casos que esa ruta no encuentra. Los casos guardados se escriben como JSON en `casos/`.

## Ejecutar el prototipo

Se necesitan SWI-Prolog, GHC (incluido `runghc`), Python 3 y Make. Desde la raíz del proyecto:

```sh
make run
```

En una terminal interactiva, la aplicación limpia la pantalla al cambiar de vista. Usa `R` para volver a dibujar, `G` para guardar el caso actual, `M` o Enter para volver al menú, y `0` para salir. Después de cada objetivo puedes pedir la justificación con `s`; para casos indeterminados se muestran modelos. Los intentos de prueba rápida tienen un límite de 3 segundos; cada análisis completo por modelos o resolución tiene uno de 30 segundos y avisa si lo supera. Al crear un caso, el asistente guía al usuario por sus datos, declaraciones, premisas y objetivos; también permite guardarlo en JSON. El menú ofrece la biblioteca avanzada, crear un caso y abrir casos guardados.

Para ejecutar las pruebas del prototipo, los motores lógicos, el puente Haskell-Prolog y la terminal:

```sh
make test
```

## Estructura

- `docs/`: documentación del proyecto.
- `haskell/`: aplicación de terminal en Haskell.
- `prolog/`: conocimientos y consultas en Prolog.
- `tests/`: pruebas del prototipo y de su interfaz.
