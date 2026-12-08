# Definición del proyecto

## 1. La idea

Detective Declarativo será una aplicación de terminal para resolver problemas de lógica matemática como los acertijos del inspector Craig. En estos problemas se parte de unas afirmaciones y se intenta averiguar qué se puede concluir a partir de ellas.

Por ejemplo, un caso puede hablar de varios sospechosos, dar condiciones sobre su culpabilidad y preguntar quiénes pueden ser culpables. Otro puede presentar declaraciones de caballeros y truhanes y pedir que se demuestre una conclusión.

El usuario traducirá el enunciado a fórmulas e indicará qué quiere encontrar o demostrar. A partir de ahí, el sistema analizará las premisas, responderá las preguntas y podrá explicar cómo llegó a cada respuesta.

## 2. Objetivos

### Objetivo general

Desarrollar un sistema de razonamiento lógico con Haskell y Prolog que permita introducir y resolver problemas de lógica proposicional y de predicados, mostrando justificaciones comprensibles de sus resultados.

### Objetivos específicos

- Permitir que el usuario escriba premisas y preguntas mediante fórmulas sencillas de leer.
- Aplicar reglas generales de lógica a distintos casos, sin programar reglas específicas para cada uno.
- Comprobar si las premisas son consistentes antes de responder.
- Determinar qué conclusiones se siguen de las premisas y cuáles no se pueden asegurar.
- Buscar individuos que cumplan una propiedad según la información del caso.
- Generar demostraciones formales paso a paso y mostrar contraejemplos cuando correspondan.
- Guardar casos en archivos y volver a abrirlos.
- Ofrecer ejemplos preparados que también sirvan para probar el sistema.

## 3. Cómo se usará

La aplicación tendrá una interfaz de terminal cuidada, con menús claros y resultados fáciles de leer. El recorrido previsto es el siguiente:

1. El usuario crea un caso nuevo o abre uno guardado.
2. Declara los símbolos y, cuando hagan falta, los individuos, categorías y relaciones del problema. Puede guardar también el enunciado original como referencia.
3. Introduce las premisas ya traducidas al lenguaje de fórmulas del sistema.
4. Añade una o varias preguntas: por ejemplo, demostrar una fórmula, buscar individuos o comprobar si una situación es posible.
5. El sistema valida la entrada y comprueba si las premisas son compatibles entre sí.
6. Si el caso es consistente, analiza cada pregunta y muestra sus respuestas. El usuario podrá solicitar la explicación de cada resultado.
7. El caso podrá guardarse en un archivo sencillo para consultarlo más adelante.

La traducción del enunciado en español a fórmulas corresponde al usuario. El sistema resolverá las fórmulas introducidas; no necesita interpretar automáticamente cualquier texto en lenguaje natural. Su finalidad es resolver problemas, no corregir intentos de demostración del usuario.

## 4. Lenguaje lógico

### Lógica proposicional

Se podrán declarar proposiciones y combinarlas mediante negación, conjunción, disyunción, implicación y equivalencia. Por ejemplo, si `A` significa «A es culpable» y `B` significa «B es culpable», una premisa podría expresar que si B es culpable, entonces A también lo es.

### Lógica de predicados

También se podrán declarar individuos, categorías, propiedades y relaciones. Por ejemplo:

- `culpable(ana)`: Ana es culpable.
- `ayudo(ana, bruno)`: Ana ayudó a Bruno.
- Una afirmación sobre todas las personas o sobre la existencia de alguna persona con una propiedad.

Se admitirán los cuantificadores «para todo» y «existe». Los casos tendrán dominios finitos y declarados: los cuantificadores se interpretarán sobre los individuos correspondientes del caso. Los nombres de individuos distintos representarán individuos distintos. Se podrán declarar categorías como personas y objetos para acotar las afirmaciones.

Para mantener el alcance finito, no se contemplan funciones que generen nuevos individuos. La forma exacta de declarar categorías, predicados, relaciones e igualdad se concretará durante el diseño.

### Escritura de fórmulas

La entrada usará palabras intuitivas en lugar de exigir símbolos matemáticos. Por ejemplo, de forma ilustrativa:

```text
no A y (B implica C)
para todo x: culpable(x) implica sospechoso(x)
```

La sintaxis acordada y ejemplos completos están en [Lenguaje de los casos](lenguaje-de-casos.md). La escritura debe permitir distinguir claramente qué significa cada fórmula y señalar los errores de entrada.

## 5. Preguntas y respuestas

Un caso puede tener varios objetivos sobre las mismas premisas. El sistema deberá permitir, al menos:

- **Demostrar una fórmula:** comprobar si se sigue necesariamente de las premisas.
- **Buscar individuos:** determinar cuáles cumplen necesariamente una propiedad, cuáles no pueden cumplirla y cuáles quedan indeterminados.
- **Comprobar una posibilidad:** averiguar si una situación es compatible con las premisas.

Para una conclusión, el resultado distinguirá si se deduce, si se deduce su negación o si ambas posibilidades siguen abiertas. Para una pregunta de posibilidad, una situación es posible si existe al menos una interpretación compatible con las premisas en la que se cumple; no significa que sea necesariamente cierta.

El sistema solo utilizará lo que se haya expresado en el caso y las reglas de la lógica. Por ejemplo, no supondrá que hay un culpable solo porque la historia trate de un robo: esa condición debe estar entre las premisas si se necesita para la conclusión.

## 6. Validación y contradicciones

Antes de resolver un caso, la aplicación comprobará que las fórmulas estén bien formadas y que sus símbolos, individuos y relaciones estén definidos correctamente. También comprobará que las premisas puedan cumplirse al mismo tiempo.

Si las premisas son inconsistentes, el sistema avisará y mostrará un conjunto de premisas que entra en conflicto. El usuario podrá revisarlas antes de continuar. La explicación del conflicto deberá indicar por qué esas premisas no pueden ser verdaderas a la vez; no es necesario que el conjunto señalado sea el más pequeño posible.

## 7. Demostraciones y explicaciones

Explicar las respuestas es una parte principal del proyecto. Cuando el usuario lo solicite, el sistema mostrará:

- Las premisas utilizadas.
- Los pasos de la deducción y las fórmulas obtenidas.
- La ley o regla aplicada en cada paso, junto con las líneas o premisas de las que parte.
- Las suposiciones temporales y cuándo dejan de utilizarse, si la demostración las necesita.

Por ejemplo:

```text
1. B implica A     Premisa
2. B               Premisa
3. A               RI1 — Modus ponens, a partir de 1 y 2
```

La primera versión deberá generar una demostración formal válida para las conclusiones que establezca; no es necesario que sea la más corta. El usuario no tendrá que elegir las reglas: el sistema podrá utilizar cualquiera de las reglas válidas disponibles.

Si una conclusión no se deduce, se mostrará un **contraejemplo**: una interpretación donde todas las premisas son verdaderas y la conclusión es falsa. Para una pregunta de posibilidad, una interpretación compatible puede mostrar que la situación es posible; si es imposible, deberá justificarse esa respuesta.

La hoja de leyes y reglas de la asignatura será la referencia para los nombres y las etiquetas, como `RI1` o `L20`, cuando corresponda. Antes de implementar cada regla se revisará que sea correcta y que se respeten sus condiciones de aplicación, especialmente las de los cuantificadores. Algunas fórmulas de la hoja pueden contener erratas; no se incorporarán sin verificarlas.

## 8. Ejemplo de caso

Un caso sencillo podría declarar que `A` y `B` significan, respectivamente, que A y B son culpables:

```text
Premisas:
1. B implica A
2. no A

Pregunta:
¿Se deduce no B?
```

El resultado esperado es que **sí se deduce `no B`**: si B fuera culpable, la primera premisa exigiría que A también lo fuera, pero la segunda lo niega. El sistema deberá poder mostrar una demostración formal de esa conclusión.

En cambio, si solo se conoce `B implica A`, no se puede asegurar `no B`. Un contraejemplo sería una interpretación en la que tanto A como B son verdaderas: la premisa se cumple, pero la conclusión `no B` es falsa.

## 9. Organización técnica

- **Haskell** gestionará la interfaz de terminal, la lectura y validación de la entrada, los archivos de casos y la presentación de los resultados.
- **Prolog** será el motor de razonamiento: trabajará con la representación de las fórmulas, las reglas generales, las demostraciones y las interpretaciones necesarias para responder.
- **Integración:** Haskell enviará los casos y preguntas a Prolog y recibirá los resultados de una forma que permita mostrar sus explicaciones.

Se utilizará lógica clásica de forma explícita. En particular, que Prolog no encuentre una afirmación no bastará para concluir que su negación es verdadera.

## 10. Casos de ejemplo y pruebas

El proyecto incluirá casos preparados para aprender a usar la aplicación y comprobar que funciona. Se tomarán como referencia los ejercicios compartidos del inspector Craig y se incluirán ejemplos de lógica proposicional y de predicados.

Los casos de prueba deberán cubrir conclusiones demostrables, preguntas indeterminadas con contraejemplos, búsqueda de individuos, uso de cuantificadores y premisas contradictorias. Las respuestas esperadas se revisarán teniendo en cuenta únicamente las premisas formalizadas.

## 11. Cuándo consideraremos terminada la primera versión

La primera versión estará lista cuando permita:

1. Crear, guardar y abrir casos nuevos desde la terminal, sin programar reglas para cada caso.
2. Introducir fórmulas proposicionales y de predicados, con individuos, categorías, relaciones y cuantificadores sobre dominios finitos.
3. Detectar errores de entrada y señalar un conjunto de premisas contradictorias.
4. Resolver varios objetivos de un mismo caso: demostraciones, búsqueda de individuos y preguntas de posibilidad.
5. Distinguir conclusiones necesarias, imposibles e indeterminadas, según corresponda a la pregunta.
6. Mostrar demostraciones formales con pasos y reglas, o contraejemplos cuando una conclusión no se deduzca.
7. Ejecutar casos de ejemplo y comprobar que sus resultados sean los esperados.

## 12. Estado del proyecto

El código conserva un prototipo anterior sobre una desaparición. Además, ya cuenta con lectura y validación de casos en Haskell, motores de evaluación por modelos para lógica proposicional y predicados finitos en Prolog, un puente probado entre ambos lenguajes y una búsqueda inicial de demostraciones proposicionales con reglas básicas. La terminal permite recorrer ejemplos o crear casos manualmente, validarlos y consultar sus objetivos; cuando encuentra una prueba proposicional dentro de las reglas implementadas, la muestra. Falta ampliar y revisar la cobertura de demostraciones, añadirlas para predicados, presentar modelos y contraejemplos detallados y guardar casos.
