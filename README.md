# Detective Declarativo

Detective Declarativo es un proyecto de programación declarativa para resolver problemas de lógica matemática, inspirado en los acertijos del inspector Craig.

La idea es que el usuario introduzca las premisas de un caso y una o varias preguntas. El sistema analizará la información y explicará sus respuestas con demostraciones o contraejemplos. Podrá trabajar tanto con lógica proposicional como con lógica de predicados.

La aplicación utiliza **PySide6** para la ventana de escritorio, **Haskell** para gestionar y validar los casos, y **Prolog** para el razonamiento. Permite explorar ejemplos, crear casos propios y guardar o abrir casos en JSON dentro de `casos/`.

## Documentación

- [Definición del proyecto](docs/definicion-del-proyecto.md): objetivos, alcance, funcionamiento, ejemplos y decisiones tomadas.
- [Plan de trabajo](docs/plan-de-trabajo.md): etapas de desarrollo y resultados esperados.
- [Lenguaje de los casos](docs/lenguaje-de-casos.md): fórmulas, declaraciones, objetivos y ejemplos previstos.
- [Cálculo de demostración](docs/calculo-de-demostracion.md): alcance lógico, reglas, certificados y criterio para garantizar pruebas.

## Estado actual

El repositorio contiene lectores y validadores de fórmulas y casos en Haskell, motores de modelos finitos en Prolog y una interfaz de escritorio. La búsqueda por reglas de inferencia se mantiene como ruta rápida; la resolución certificada cubre otros casos dentro del dominio finito. Los casos guardados se escriben como JSON en `casos/`.

## Ejecutar la aplicación

Se necesitan SWI-Prolog, GHC (incluido `runghc`), Make, Python 3 y PySide6. En Ubuntu puedes instalar PySide6 con `sudo apt install python3-pyside6.qtwidgets` y usar el Python del sistema:

```sh
make run PYTHON=/usr/bin/python3
```

También puedes preparar un entorno virtual desde la raíz del proyecto:

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

Después ejecuta:

```sh
make run
```

Selecciona un expediente en la biblioteca o crea uno desde el editor. Las premisas y preguntas se escriben una por línea. En resultados puedes elegir cada pregunta y solicitar su explicación; los casos propios se pueden guardar y abrir desde **Mis casos**. La búsqueda rápida tiene un límite de 3 segundos y cada análisis completo por modelos o resolución, uno de 30 segundos.

Para ejecutar las pruebas de los motores y del servicio que utiliza la ventana:

```sh
make test
```

## Estructura

- `docs/`: documentación del proyecto.
- `escritorio/`: ventana gráfica con PySide6.
- `haskell/`: gestión de casos, validación y servicio para la interfaz.
- `prolog/`: conocimientos y consultas en Prolog.
- `tests/`: pruebas de la aplicación, el servicio y los motores lógicos.
