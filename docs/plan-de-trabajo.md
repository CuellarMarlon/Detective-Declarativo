# Plan de trabajo

Este plan divide el desarrollo de Detective Declarativo en partes pequeñas. Al terminar cada etapa revisaremos lo construido y ajustaremos la siguiente si hace falta.

## 1. Preparar la base del proyecto

**Objetivo:** tener una estructura cómoda para desarrollar y probar la nueva aplicación.

- Revisar el prototipo actual y decidir qué partes pueden aprovecharse.
- Organizar el código de Haskell y Prolog según sus responsabilidades.
- Preparar una forma sencilla de ejecutar la aplicación y las pruebas.

**Resultado esperado:** proyecto organizado, con instrucciones básicas de ejecución y una primera prueba funcionando.

## 2. Definir el lenguaje de los casos

**Objetivo:** acordar cómo se escribirán y representarán los problemas.

- Definir la sintaxis con palabras sencillas para conectores, cuantificadores y paréntesis.
- Definir cómo se declaran proposiciones, individuos, categorías y relaciones.
- Representar premisas y objetivos de manera que Haskell y Prolog puedan trabajar con ellos.
- Aclarar cómo se interpretan los dominios finitos y las categorías.

**Resultado esperado:** ejemplos de casos escritos en el lenguaje acordado y una representación interna clara. En esta etapa todavía no es necesario resolverlos.

## 3. Leer y validar fórmulas

**Objetivo:** convertir lo que escribe el usuario en fórmulas que el sistema pueda entender.

- Leer fórmulas proposicionales y de predicados.
- Detectar errores de escritura, paréntesis, variables y símbolos no declarados.
- Informar los errores con mensajes que ayuden a corregirlos.
- Comprobar que los casos válidos puedan pasarse al motor lógico.

**Resultado esperado:** el usuario puede introducir un caso y saber si sus fórmulas son válidas.

## 4. Resolver problemas proposicionales

**Objetivo:** obtener respuestas fiables para casos de lógica proposicional.

- Comprobar si las premisas son compatibles.
- Determinar si una conclusión se deduce, si se deduce su negación o si queda indeterminada.
- Comprobar si una situación es posible y generar interpretaciones que sirvan de ejemplo o contraejemplo.
- Señalar un conjunto de premisas en conflicto cuando haya contradicción.

**Resultado esperado:** resolver casos proposicionales pequeños y comprobar sus respuestas con ejemplos conocidos.

## 5. Añadir lógica de predicados

**Objetivo:** resolver casos con individuos, categorías, propiedades, relaciones y cuantificadores.

- Evaluar las fórmulas sobre los dominios finitos declarados.
- Aplicar el análisis de consistencia, conclusiones y posibilidades a estos casos.
- Buscar individuos para los que una propiedad sea necesaria, imposible o indeterminada.
- Comprobar el funcionamiento con problemas de predicados preparados.

**Resultado esperado:** resolver preguntas sobre individuos y relaciones, además de las proposicionales.

## 6. Construir demostraciones y explicaciones

**Objetivo:** explicar formalmente las respuestas del sistema.

- Revisar las leyes y reglas de la hoja de la asignatura, incluidas sus condiciones y posibles erratas.
- Implementar reglas válidas y guardar los pasos necesarios para justificar una conclusión.
- Mostrar premisas, suposiciones, pasos y reglas utilizadas, con sus etiquetas cuando corresponda.
- Ampliar la búsqueda proposicional inicial y comprobarla con ejercicios del curso.
- Diseñar después las demostraciones de predicados, respetando las condiciones de sus reglas.
- Presentar los contraejemplos de forma clara cuando una conclusión no se deduzca.
- Verificar que cada demostración sea válida; no tiene que ser la más corta.

**Resultado esperado:** el usuario puede solicitar una demostración formal o un contraejemplo para entender una respuesta. La demostración formal es parte obligatoria de la primera versión.

La revisión de las reglas y el diseño de las explicaciones comenzarán desde las etapas anteriores, para que el motor pueda conservar la información necesaria. Esta etapa completa y verifica la generación de demostraciones tanto para proposiciones como para predicados. Si la búsqueda no logra construir una demostración, el sistema deberá indicarlo con claridad y no presentar una comprobación mediante modelos como si fuera una prueba formal.

Ya existe una búsqueda inicial de pruebas por reglas RI. Para garantizar cobertura dentro del fragmento finito, se añadió clausificación, resolución y un verificador de certificados. La clausificación se comprueba contra todas las asignaciones finitas y cada paso de resolución cita sus cláusulas de origen. Falta convertir las transformaciones a forma clausular en una derivación detallada con leyes de la hoja y validar más ejercicios.

## 7. Completar la aplicación de terminal

**Objetivo:** unir las piezas en una aplicación cómoda de usar.

- Crear menús para introducir casos y una o varias preguntas.
- Guardar y abrir casos mediante archivos sencillos.
- Presentar resultados, contradicciones y explicaciones de forma ordenada.
- Mostrar mensajes claros ante errores o consultas que no puedan completarse.

**Resultado esperado:** se puede recorrer un caso completo desde la terminal, desde su creación hasta la consulta de las respuestas.

## 8. Preparar ejemplos y comprobar el conjunto

**Objetivo:** verificar que las partes funcionan juntas y que el proyecto cumple lo acordado.

- Preparar casos inspirados en los ejercicios del inspector Craig y otros de predicados.
- Probar conclusiones demostrables, casos indeterminados, contradicciones y búsquedas de individuos.
- Comprobar que los casos guardados se puedan volver a abrir y resolver.
- Revisar las demostraciones, los contraejemplos y los mensajes de error.
- Actualizar las instrucciones de uso y contrastar el resultado con los criterios de la definición del proyecto.

**Resultado esperado:** una primera versión documentada y comprobada con casos representativos.

## Orden de trabajo

Avanzaremos siguiendo estas etapas, pero no dejaremos todas las pruebas para el final: cada parte tendrá ejemplos y comprobaciones desde que se construya. Al acabar una etapa, revisaremos juntos el resultado antes de continuar.
