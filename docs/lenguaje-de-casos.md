# Lenguaje de los casos

Este documento define el lenguaje que se introduce desde el editor de escritorio. Cada caso se valida en Haskell, se analiza sobre dominios finitos y se comunica al motor Prolog mediante el servicio JSON.

## Un caso por partes

Un caso contiene un título, un enunciado opcional, declaraciones, premisas y uno o varios objetivos. Las declaraciones explican qué símbolos e individuos se usan; las premisas expresan lo que se sabe; los objetivos indican qué se desea averiguar.

El usuario introducirá estas partes desde el editor de escritorio. Los ejemplos de este documento las agrupan para facilitar la lectura. Los casos se guardan como JSON con una versión del formato y fórmulas representadas como estructuras, no como código ejecutable.

## Nombres y declaraciones

- Los nombres comienzan con una letra y pueden contener letras, números y guiones bajos. Se distinguen mayúsculas y minúsculas. En la interfaz se recomienda escribir nombres en minúsculas para individuos y predicados.
- Las palabras reservadas son `no`, `y`, `o`, `implica`, `si_y_solo_si`, `para`, `todo`, `existe`, `en`, `buscar`, `demostrar` y `posibilidad`, además de estas tres últimas con mayúscula inicial; no se usan como nombres.
- Una **proposición**, como `A`, representa una afirmación completa. Su significado puede escribirse como descripción: «A es culpable».
- Un **individuo**, como `ana`, representa una persona, objeto u otro elemento del caso. Cada nombre declarado representa un individuo diferente.
- Una **categoría**, como `persona`, reúne individuos declarados. Una misma persona u objeto puede pertenecer a varias categorías. En el editor se escribe `persona=ana,bruno`.
- Un **predicado** tiene un nombre y un número fijo de argumentos. Por ejemplo, `culpable` recibe uno y `ayudo` recibe dos. Los argumentos siempre representan individuos. En el editor se declara como `culpable/1` o `ayudo/2`.
- Una **variable**, como `x`, representa un individuo. Debe estar dentro del alcance de un cuantificador o ser la variable indicada en un objetivo de búsqueda.

Para evitar confusiones, no se permite declarar el mismo nombre como proposición, individuo, categoría o predicado en un mismo caso. Los argumentos de un predicado se escriben en el orden indicado al declararlo.

## Fórmulas

Una fórmula puede ser una proposición declarada, una aplicación de un predicado o una combinación de otras fórmulas:

| Expresión | Significado |
| --- | --- |
| `A` | La proposición A. |
| `culpable(ana)` | Ana tiene la propiedad `culpable`. |
| `ayudo(ana, bruno)` | Ana ayudó a Bruno. |
| `no A` | A no se cumple. |
| `A y B` | Se cumplen A y B. |
| `A o B` | Se cumple A, B o ambas. |
| `A implica B` | Si se cumple A, se cumple B. |
| `A si_y_solo_si B` | A y B tienen el mismo valor de verdad. |
| `para todo x en persona: culpable(x)` | Cada individuo de `persona` es culpable. |
| `existe x en persona: culpable(x)` | Al menos un individuo de `persona` es culpable. |

Las fórmulas pueden anidarse, por ejemplo: `para todo x en persona: (culpable(x) implica sospechoso(x))`. No se admiten funciones que creen nuevos individuos ni predicados como argumentos de otros predicados.

### Paréntesis y orden de lectura

Los paréntesis sirven para agrupar y hacen más fácil leer las fórmulas. Sin paréntesis se aplicará este orden, de mayor a menor prioridad:

1. `no`.
2. `y`.
3. `o`.
4. `implica`.
5. `si_y_solo_si`.

Los operadores binarios repetidos al mismo nivel se agrupan de izquierda a derecha, excepto `implica`, que se agrupa de derecha a izquierda. Así, `A implica B implica C` significa `A implica (B implica C)`. El cuerpo de un cuantificador se extiende desde los dos puntos hasta el final de la fórmula que lo contiene; se pueden usar paréntesis para limitarlo.

## Dominios y cuantificadores

En un caso con individuos, el dominio general es el conjunto completo de los individuos declarados y debe ser finito y no vacío. Cada categoría contiene los individuos que se le asignan; puede estar vacía. Los cuantificadores llevan una categoría explícita y recorren solo sus integrantes.

En una categoría vacía, una afirmación universal es verdadera y una existencial es falsa. Los nombres distintos representan individuos distintos, pero el sistema no añadirá otras premisas sobre ellos. Por ejemplo, declarar tres personas no afirma que alguna sea culpable.

Como las respuestas dependen del dominio declarado, las explicaciones deberán indicar cuándo usan que su lista de individuos es completa o que dos nombres representan individuos distintos.

## Objetivos

Cada objetivo tiene un tipo y una fórmula:

- **Demostrar:** comprobar si una fórmula cerrada se sigue de las premisas.
- **Posibilidad:** comprobar si una fórmula cerrada puede ser verdadera junto con las premisas.
- **Buscar:** indicar una variable, una categoría y una fórmula. El sistema comprobará la fórmula para cada individuo de esa categoría y distinguirá los casos necesarios, imposibles e indeterminados.

Una fórmula cerrada no tiene variables libres. En una búsqueda solo puede quedar libre la variable indicada; las demás deben estar ligadas por cuantificadores. Las preguntas de posibilidad y de búsqueda se responden respecto a las premisas del caso, no añadiendo las conclusiones de objetivos anteriores como nuevas premisas.

La búsqueda se escribe, por ejemplo, `buscar x en persona: culpable(x)` (también se admite `Buscar`). Su variable no debe coincidir con un nombre declarado en el caso; así no se confunde con un individuo u otro símbolo.

Los otros objetivos se escriben como `demostrar: no B` y `posibilidad: A y B`. También se admiten `Demostrar` y `Posibilidad` con mayúscula inicial.

La igualdad entre individuos y las fórmulas que la usan quedan pendientes de diseño; no se asumirá una sintaxis para ellas en esta etapa.

## Ejemplo proposicional

```text
Título: Sospechosos A y B

Proposiciones:
  A: A es culpable
  B: B es culpable

Premisas:
  B implica A
  no A

Objetivos:
  Demostrar: no B
  Posibilidad: B
```

El resultado esperado es que `no B` se deduce y que `B` no es posible junto con las premisas. La demostración deberá justificar la conclusión usando reglas válidas.

## Ejemplo de predicados

```text
Título: Personas sospechosas

Individuos: ana, bruno
Categoría persona: ana, bruno
Predicados:
  culpable(individuo)
  sospechoso(individuo)

Premisas:
  para todo x en persona: (culpable(x) implica sospechoso(x))
  culpable(ana)

Objetivos:
  Demostrar: sospechoso(ana)
  Buscar x en persona: culpable(x)
```

Se deduce que Ana es sospechosa. En la búsqueda, Ana es necesariamente culpable; la culpabilidad de Bruno queda indeterminada. El caso no afirma que Bruno sea inocente ni que Ana sea la única culpable.

## Representación interna y comunicación

Haskell leerá el texto y lo convertirá en una estructura que distinga proposiciones, predicados, conectores y cuantificadores. El caso también guardará las declaraciones, premisas y objetivos por separado. Las variables cuantificadas deben conservar su alcance, incluso si se repite un nombre dentro de una fórmula anidada.

Prolog recibirá una representación estructurada equivalente, no texto arbitrario para ejecutarlo como código. Por ejemplo, la fórmula `no B` podría representarse conceptualmente como `negacion(proposicion('B'))`. El formato concreto de intercambio y almacenamiento se definirá al integrar ambos lenguajes.

Los resultados también deberán conservar su tipo: conclusión demostrada, negación demostrada, indeterminación, posibilidad o imposibilidad, contradicción y error. Las demostraciones y los contraejemplos se asociarán al objetivo que justifican.

### Representación interna actual

Como primer contrato para el motor, las fórmulas de predicados se representan así:

```prolog
prop(a)
pred(culpable, [ana])
neg(F)
conj(F, G)
disy(F, G)
implica(F, G)
equiv(F, G)
forall(x, persona, F)
exists(x, persona, F)
```

Una variable dentro de los argumentos se escribe `var(x)`. Los dominios se pasan como una lista de pares categoría-individuos, por ejemplo `[persona-[ana, bruno]]`. El módulo `prolog/logica_predicados.pl` genera interpretaciones para los predicados que aparecen al expandir las fórmulas sobre esos dominios finitos. Una relación con dos argumentos, como `pred(ayudo, [ana, bruno])`, se trata como un átomo lógico propio.

Esta representación es interna al motor y no debe copiarse en el editor ni confundirse con el formato JSON. La evaluación por modelos permite comprobar consecuencia e indeterminación; las demostraciones que se muestran al usuario se construyen y verifican desde el servicio.

El puente está en `haskell/PrologBridge.hs`. Convierte las fórmulas de Haskell a estos términos, llama a SWI-Prolog y transforma los estados devueltos en resultados de Haskell. Para búsquedas sustituye la variable buscada por cada individuo del conjunto indicado y analiza cada instancia por separado. La aplicación de escritorio accede al motor mediante el servicio JSON de `haskell/Servicio.hs`, guarda casos con `haskell/CasoJSON.hs` y muestra sus justificaciones en PySide6.

## Campos del editor

El editor separa el caso en los siguientes campos:

- **Título:** nombre legible del expediente.
- **Proposiciones:** una proposición por línea; puede quedar vacío en un caso de predicados.
- **Individuos:** una persona, objeto o elemento por línea.
- **Categorías:** una categoría por línea con el formato `nombre=miembro1,miembro2`.
- **Predicados y argumentos:** un predicado por línea con el formato `nombre/aridad`.
- **Premisas:** una fórmula por línea.
- **Preguntas:** un objetivo por línea.

Las categorías y los predicados se introducen por líneas en la interfaz; el servicio los serializa internamente para Haskell. Las premisas y objetivos deben usar únicamente símbolos declarados en el caso.

## Guardado y ejecución

Al validar un caso, Haskell comprueba el contexto, analiza las fórmulas y devuelve los resultados a la aplicación. Los casos guardados son archivos JSON con el título, el contexto, las premisas y los objetivos. No se debe editar manualmente el JSON para introducir fórmulas: la vía soportada es el editor de la aplicación.

Para iniciar la aplicación desde la raíz del repositorio:

```text
make run PYTHON=/usr/bin/python3
```
