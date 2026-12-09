# Cálculo de demostración y garantía de resultados

## 1. Alcance que queremos completar

La primera versión tendrá un dominio finito y explícito para cada caso, sin funciones que creen individuos nuevos. Admitirá las fórmulas proposicionales acordadas y fórmulas de predicados con variables, relaciones y cuantificadores restringidos a conjuntos declarados.

La lista declarada de individuos y los miembros de cada conjunto se considerarán completos para el caso. Una variable cuantificada recorre exactamente los individuos de su conjunto. La igualdad entre individuos y los símbolos de función quedan fuera del alcance inicial.

Este límite permite decidir el resultado: cada cuantificador se puede evaluar sobre un número finito de individuos y cada predicado produce un número finito de átomos básicos.

## 2. Resultados que el sistema debe dar

Cada objetivo tendrá una respuesta adecuada a su estado:

- Si las premisas implican la conclusión, mostrar una demostración formal verificada.
- Si implican su negación, mostrar una demostración de la negación.
- Si no determinan la conclusión, mostrar modelos compatibles que permitan verla verdadera y falsa.
- Si se pregunta por una posibilidad, mostrar un modelo que la satisfaga o justificar que no existe.
- Si las premisas son incompatibles, mostrar un conjunto de premisas que produce la contradicción.
- Para una búsqueda, dar estos resultados por cada individuo del conjunto consultado.

Una conclusión indeterminada no tiene una demostración desde las premisas: el resultado correcto es el contraejemplo. Las premisas inconsistentes se informarán antes de responder objetivos ordinarios.

## 3. Cálculo completo en el fragmento finito

Para proposiciones y predicados con dominios finitos, los cuantificadores se expanden sobre los individuos declarados:

- `para todo x en conjunto: F(x)` se convierte en la conjunción de sus instancias para cada miembro.
- `existe x en conjunto: F(x)` se convierte en la disyunción de sus instancias para cada miembro.

En un conjunto vacío, la expansión universal es verdadera y la existencial falsa. Después, las fórmulas se convierten a forma clausular. La conversión se comprueba evaluando su equivalencia para todas las asignaciones de los átomos básicos.

Para demostrar que una conclusión se sigue, se agregan las premisas y la negación de la conclusión y se aplica **resolución** hasta obtener la cláusula vacía. Si la cláusula vacía se obtiene, las premisas junto con la negación de la conclusión son incompatibles; se cierra con reducción al absurdo (`RI9a`). La resolución es una regla formal válida y completa para este problema finito. Es una regla adicional al conjunto impreso en la hoja y se identifica con su propio nombre, sin atribuirle una etiqueta de la hoja.

El procedimiento es completo en el alcance declarado: si las premisas finitas implican la conclusión, la refutación por resolución existe. Puede, sin embargo, crecer exponencialmente debido a la expansión de cuantificadores y a la forma clausular.

## 5. Certificado y verificador

El certificado actual registra las cláusulas iniciales y cada resolvente, con los identificadores de las cláusulas de las que procede y el literal usado para resolver. El paso final es la cláusula vacía y la conclusión se obtiene por reducción al absurdo. El formato se muestra numerado (`R1`, `R2`, …); queda pendiente convertir, cuando se solicite una deducción en el sistema exacto de la asignatura, cada transformación de clausificación a pasos RI/L individuales.

Cada paso de resolución incluye:

- La fórmula obtenida.
- La regla o ley aplicada.
- Las líneas de las que depende.
- El nivel de suposición abierta, si forma parte de una subprueba.
- La condición de dominio requerida para una regla de predicados.

El verificador independiente comprueba la expansión clausular contra todas las asignaciones finitas, cada paso de resolución contra sus cláusulas parentales y la presencia de la cláusula vacía. Haskell solo muestra el certificado si el verificador lo acepta. El demostrador anterior de deducción natural se mantiene como ruta rápida para pruebas sencillas; si no encuentra una prueba verificada, el puente usa la refutación completa.

La salida muestra el nombre de resolución y los identificadores de las cláusulas parentales. La reducción al absurdo final lleva la etiqueta `RI9a`. Las reglas derivadas o propias del tratamiento finito se identifican claramente, sin asignarles una etiqueta de la hoja que no les pertenezca.

## 6. Revisar la hoja de leyes

La hoja de la asignatura se revisará antes de usarla como base del demostrador. Algunas expresiones impresas parecen tener errores. Por ejemplo:

- **L28**, tal como aparece, concluye `B` a partir de dos copias de `A implica B`; eso no es válido.
- **L32**, tal como aparece, concluye `no A` a partir de `A implica A`; tampoco es válido.
- **L51**, de universal a existencial, requiere que el dominio no sea vacío. Para un conjunto declarado vacío no puede aplicarse.

También se documentarán las condiciones de aplicación de las reglas de generalización, instanciación y descarga de suposiciones. El sistema usará solo reglas revisadas y válidas.

## 7. Comprobaciones de completitud y corrección

Para cada caso de prueba se comprobarán dos direcciones:

1. Si el evaluador por modelos dice que una conclusión se deduce, el demostrador debe producir un certificado y el verificador debe aceptarlo.
2. Si el verificador acepta un certificado, el evaluador por modelos debe confirmar que la conclusión se sigue de las premisas.

También se probarán modelos de contraejemplo, modelos que confirmen posibilidades, conjuntos vacíos, cuantificadores anidados, relaciones de varios argumentos y contradicciones. La búsqueda completa no tiene un límite de profundidad que pueda ocultar una refutación válida; su límite práctico es el tiempo y el tamaño de la forma clausular.

El coste puede ser exponencial en el número de átomos básicos. Los casos grandes pueden tardar o consumir muchos recursos; aún falta añadir un límite de ejecución que permita informar de ese caso sin confundirlo con una demostración de que algo no se deduce.

## 8. Situación actual

La evaluación por modelos y la refutación por resolución están implementadas para el fragmento proposicional y de predicados finitos. El buscador de reglas naturales sigue como ruta rápida; la resolución verificada completa los casos donde ese buscador no alcanza la conclusión. También se muestran modelos para resultados indeterminados y se busca un conjunto mínimo de premisas en conflicto. La salida de resolución es un certificado formal en cálculo de resolución con cierre por `RI9a`; la traducción detallada de clausificación a la secuencia de leyes de la hoja aún puede ampliarse.
