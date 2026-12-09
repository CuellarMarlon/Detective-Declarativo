# Detective Declarativo

Detective Declarativo es un proyecto de programación declarativa para resolver problemas de lógica matemática, inspirado en los acertijos del inspector Craig.

La idea es que el usuario introduzca las premisas de un caso y una o varias preguntas. El sistema analizará la información y explicará sus respuestas con demostraciones o contraejemplos. Podrá trabajar tanto con lógica proposicional como con lógica de predicados.

La aplicación se desarrollará con **Haskell y Prolog** y tendrá una interfaz de terminal. Actualmente permite explorar ejemplos y crear casos proposicionales o de predicados escribiendo sus declaraciones, premisas y objetivos.

## Documentación

- [Definición del proyecto](docs/definicion-del-proyecto.md): objetivos, alcance, funcionamiento, ejemplos y decisiones tomadas.
- [Plan de trabajo](docs/plan-de-trabajo.md): etapas de desarrollo y resultados esperados.
- [Lenguaje de los casos](docs/lenguaje-de-casos.md): fórmulas, declaraciones, objetivos y ejemplos previstos.
- [Cálculo de demostración](docs/calculo-de-demostracion.md): alcance lógico, reglas, certificados y criterio para garantizar pruebas.

## Estado actual

El repositorio conserva el prototipo anterior sobre un caso fijo de desaparición. También contiene lectores y validadores de fórmulas y casos en Haskell, motores de modelos finitos, un demostrador completo por resolución con certificados verificados y una terminal para consultar ejemplos o crear casos manualmente. La búsqueda natural-deduction se mantiene como ruta rápida; el certificado completo de resolución cubre los casos que esa ruta no encuentra. Quedan pendientes la traducción de la clausificación a líneas de las reglas de la asignatura y guardar casos.

## Ejecutar el prototipo

Se necesitan SWI-Prolog, GHC (incluido `runghc`), Python 3 y Make. Desde la raíz del proyecto:

```sh
make run
```

En una terminal interactiva, la aplicación limpia la pantalla al cambiar de vista. Usa `R` para volver a dibujar la pantalla actual, `M` o Enter para volver al menú desde un caso, y `0` para salir. La creación de un caso guía al usuario por datos, declaraciones, premisas y objetivos, y muestra un resumen para confirmar antes de resolverlo.

Para ejecutar las pruebas del prototipo, los motores lógicos, el puente Haskell-Prolog y la terminal:

```sh
make test
```

## Estructura

- `docs/`: documentación del proyecto.
- `haskell/`: aplicación de terminal en Haskell.
- `prolog/`: conocimientos y consultas en Prolog.
- `tests/`: pruebas del prototipo y de su interfaz.
