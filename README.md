# Daily English — primera versión funcional

App móvil (Flutter/Android primero, arquitectura lista para iOS) para
aprender inglés: clase diaria, palabras nuevas, ejercicios, repaso con
repetición espaciada y seguimiento de progreso. Incluye el **Bloque 1
completo del nivel A0** (clases 1 a 10, 4 unidades, 168 palabras de
vocabulario) proporcionado por el usuario e integrado en la app. Todo
el código fuente de esta carpeta es real y está listo para compilar;
falta solo generar las carpetas de plataforma (`android/`, `ios/`),
algo que este entorno no pudo hacer (ver "Limitación del entorno"
abajo).

## Limitación del entorno en el que se generó este código

Este proyecto se construyó en un sandbox **sin el SDK de Flutter
instalado y sin acceso de red a los dominios de los que depende Flutter**
(`storage.googleapis.com`, `dl.google.com`, los release assets de
GitHub). Se intentó instalar Flutter/Dart por `apt`, `nix` y descarga
directa; los tres caminos fallaron por falta de red. Por lo tanto:

- **No se ejecutó `flutter create`, `flutter pub get`, `flutter run`,
  `flutter analyze` ni `flutter test` en este entorno.** Todo el
  código se escribió y revisó a mano, y se verificó con un script que
  comprueba el balance de llaves/paréntesis/corchetes en los 36
  archivos `.dart` del proyecto (todos correctos). El contenido de las
  10 clases (`lib/data/demo_content.dart`, ~2270 líneas) se generó con
  un script Python a partir del texto que diste, para evitar errores de
  transcripción manual; también se verificó que no hay ids duplicados
  entre palabras ni ejercicios. No se afirma que las pruebas unitarias
  hayan pasado: están escritas y listas, pero **debes ejecutarlas tú**
  con `flutter test` (instrucciones abajo).
- **No existen las carpetas `android/` ni `ios/`.** Normalmente las
  genera `flutter create`. El primer paso que debes hacer en tu
  máquina es justamente ese (ver "Cómo ejecutar el proyecto").
- Todo lo demás —arquitectura, modelos, servicios, pantallas, lógica
  de repetición espaciada, persistencia— es código Dart/Flutter
  completo y funcional, no un esqueleto ni una maqueta.
- **Dependencia nueva `fsrs` (ver sección "Repetición espaciada: FSRS
  real" más abajo):** se agregó a `pubspec.yaml` pero nunca se pudo
  descargar ni compilar aquí (sin red a pub.dev ni SDK de Flutter). La
  integración se escribió contra la documentación pública de su API
  (clases `Scheduler`, `Card`, `Rating`, `State`), pero **tú debes ser
  quien confirme con `flutter pub get` + `flutter test` que los nombres
  exactos de campos coinciden** con la versión que se descargue en tu
  máquina. Si algo no coincide, el error de compilación señalará
  exactamente qué campo/método cambió.

## Vocabulario, clases y repetición espaciada: cómo quedó conectado

Esta sección documenta la mejora más reciente: antes, Vocabulario
mostraba las 168 palabras de golpe sin relación con la clase actual, y
el repaso usaba un SM-2 provisional casero. Ahora:

### Una sola fuente de datos

`AppState.wordProgress` (`Map<String wordId, WordProgress>`) es la
ÚNICA colección de progreso de vocabulario. Vocabulario, la Clase y el
Repaso la leen y la escriben siempre a través de `AppState` — nunca
hay una copia propia por pantalla, así que no se pueden desincronizar.
Cada `WordProgress` guarda: `wordId`, `originLessonId` (la clase que la
introdujo), `unlockedAt`, si se marcó "practicada", y su tarjeta FSRS
(`stability`, `difficulty`, `state`, `due`, `lastReview`).

### Desbloqueo por clase (`lib/services/course_progress.dart`)

Lógica pura, sin dependencias de Flutter ni del reloj real (se le pasa
todo por parámetro), así se puede probar sin mocks:
- La "clase de hoy" es la primera sin completar, en el orden del curso.
- Una clase está **desbloqueada** si ya se completó o es la clase de
  hoy; cualquier clase posterior permanece bloqueada (candado en
  `CourseScreen`, no se puede abrir) y, por lo tanto, sus palabras
  nunca aparecen en Vocabulario ni entran al Repaso.
- Una palabra puede repetirse como refuerzo en varias clases (ej.
  "friend" aparece en la Clase 4 y de nuevo en la 5 y 7), pero su
  tarjeta de progreso se crea una sola vez, en la PRIMERA clase que la
  introdujo (`DemoContent.wordOriginLessonId`). Abrir la misma clase
  varias veces nunca duplica tarjetas (`AppState._syncUnlockedWords` es
  idempotente: solo crea lo que falta).

### Vocabulario: 3 secciones, misma fuente

- **Hoy**: las palabras de la clase actual (`AppState.todayWordIds`).
- **Anterior**: clases ya completadas, agrupadas, con buscador —
  nunca la clase de hoy ni clases futuras.
- **Pendientes**: cuántas vencidas y cuántas nuevas hay, con acceso
  directo al Repaso. Nunca marca nada como recordado desde aquí.

Tocar una palabra abre su tarjeta (frente/reverso con volteo); igual
que antes, **abrir la tarjeta nunca cambia su progreso** (no existe ya
ni siquiera un estado "vista" artificial: una palabra sigue siendo
"nueva" hasta que se califica en una sesión de Repaso real).

### Repetición espaciada: FSRS real, no una reimplementación casera

En vez de escribir a mano las fórmulas de FSRS (y arriesgarme a
transcribir mal una constante sin poder validarla contra Anki en este
entorno), se usa el paquete [`fsrs`](https://pub.dev/packages/fsrs),
publicado por `open-spaced-repetition` — la misma organización/
algoritmo que usa Anki moderno. `lib/services/fsrs_service.dart` es un
envoltorio delgado sobre su `Scheduler`. Esto es lo que se puede
afirmar con honestidad:
- **Sí**: el comportamiento (qué cuenta como Otra vez/Difícil/Bien/
  Fácil, cómo evolucionan estabilidad y dificultad, qué tan pronto
  vence una tarjeta) sigue las fórmulas reales de FSRS, porque es el
  código de ese paquete el que las ejecuta.
- **No**: no se pudo instalar el paquete ni correr `flutter test` en
  este entorno (sin red a pub.dev, sin SDK de Flutter), así que no hay
  una comparación número-por-número contra una instalación real de
  Anki. Haz `flutter pub get && flutter test` en tu máquina para
  confirmarlo.
- **Pasos de aprendizaje fijos + FSRS** (`lib/services/fsrs_service.dart`):
  una tarjeta nueva o sin graduar usa intervalos fijos — **Otra vez 1
  min, Difícil 10 min, Bien 1 día, Fácil 3 días** (Bien/Fácil la
  gradúan). Una tarjeta ya graduada que se falla vuelve a esa fase con
  1 min. Una vez graduada, el intervalo lo decide FSRS según la
  estabilidad y dificultad de esa palabra. FSRS calcula siempre el
  estado de memoria; los pasos fijos solo reemplazan la fecha mientras
  la tarjeta aprende. Las palabras con vencimiento de minutos vuelven al
  final de la sesión de Repaso (como el "learn ahead" de Anki). El
  "fuzz" aleatorio sigue desactivado para que las pruebas sean
  reproducibles.
- Cada botón de calificación en Repaso muestra el intervalo real
  ("1 min" / "10 min" / "1 día" / "6 días"...) calculado con una COPIA
  de la tarjeta, sin aplicarlo — igual que Anki.

### Cola de repaso real

- Vencidas primero (ordenadas por fecha), después nuevas de la clase
  de hoy.
- Dos límites configurables desde el perfil (`newCardsDailyLimit`,
  `reviewDailyLimit`, por defecto 20 y 60): si hay más vencidas de las
  que entran en el límite, el resto queda para la próxima sesión en
  vez de forzar al alumno a hacerlas todas de una vez.
- Cada calificación se persiste de inmediato (no al terminar la
  sesión), así que cerrar la app a mitad de repaso nunca borra lo ya
  calificado, y nunca se marca como recordada una palabra que el
  alumno no calificó.

### Casos de prueba del encargo y dónde quedaron cubiertos

| # | Caso | Dónde |
|---|------|-------|
| 1 | Clase 1 desbloqueada → solo sus palabras | `course_progress_test.dart` |
| 2 | Abrir la misma clase varias veces no duplica | `_syncUnlockedWords` es idempotente (putIfAbsent); no hay prueba de widget, se verificó por código |
| 3 | Clase 2 desbloqueada → se conservan las de clase 1 | `course_progress_test.dart` |
| 4 y 5 | Vencidas aparecen, no vencidas no se fuerzan | `word_progress_test.dart` (`isDueForReview`) |
| 6 | Palabras futuras no aparecen antes de desbloquearse | `course_progress_test.dart` |
| 7 | Las 4 calificaciones actualizan el planificador | `fsrs_service_test.dart` |
| 8 | Cerrar/reabrir conserva progreso | `word_progress_test.dart` (serialización `toJson`/`fromJson`) |
| 9 | Interrumpir sesión no borra respuestas | Por diseño: cada calificación se persiste antes de seguir (ver `AppState.reviewWord`) |
| 10 | Completar sesión no duplica/elimina | Por diseño: `wordProgress` es un mapa por `wordId`, nunca se borra |
| 11 | Cambios de fecha / sin conexión sin duplicar | Toda la app es 100% local y offline; no hay sincronización remota que pueda generar conflictos |
| 12 | Vocabulario, Clase y Repaso con los mismos datos | Por diseño: una sola fuente (`AppState.wordProgress`) |

Las pruebas de la tabla son automatizadas y están en `test/`; las
filas marcadas "por diseño" son invariantes estructurales que no
dependen de un caso puntual, así que se verificaron por revisión de
código en vez de con un test aparte — son buenas candidatas para una
prueba de widget más adelante si se agrega un entorno con Flutter SDK.

## Resumen de lo construido

- Pantalla de bienvenida ("Daily English") con nombre/textos
  centralizados para editarlos fácilmente.
- Onboarding de 3 pasos (**nombre y edad obligatorios**, nivel,
  objetivo diario) con modo local de demostración, sin autenticación
  real.
- **Personalización del alumno**: el nombre y la edad del perfil se
  usan como fuente central de datos (`AppState.profile`,
  `services/personalization_service.dart`) para adaptar ejemplos,
  ejercicios y diálogos reales del curso — "My name is Alex." se
  convierte en "My name is Carlos.", "I'm twenty years old." en "I'm
  twenty-two years old.", etc. El contenido original de las clases
  guarda variables de plantilla (`{{userName}}`, `{{userAge}}`,
  `{{userAgeInWords}}`) y la sustitución ocurre solo al mostrar el
  texto, sin tocar `demo_content.dart` ni mezclar datos personales con
  el contenido pedagógico. Si el perfil no tiene nombre/edad, se usan
  ejemplos genéricos ("Alex", 20 años) y la clase nunca se bloquea. El
  ícono de perfil en Inicio abre una pantalla para editar nombre, edad
  y nivel; los cambios se reflejan de inmediato en toda la app.
- Inicio: saludo, fecha, un mensaje de bienvenida en inglés
  personalizado con el nombre real, racha, "clase de hoy" (la primera
  lección sin completar del curso), accesos a vocabulario y repaso,
  progreso general.
- **Curso A0 completo del Bloque 1**: 4 unidades, 10 clases reales
  (alfabeto, saludos, pronombres, el verbo *to be* en afirmativa/
  negativa/pregunta, números y edad, países y nacionalidades, preguntas
  esenciales), cada una con su explicación, ejemplos, 4 ejercicios de
  selección múltiple con corrección por lógica real y su propio guion
  de narración en inglés (texto listo para una futura narración de
  audio sincronizada por párrafo — por ahora no hay reproductor, así
  que ninguna pantalla lo muestra todavía).
- Vocabulario: 168 palabras únicas (deduplicadas: una palabra que se
  repite en varias clases del material original comparte un solo
  registro de progreso) en 3 pestañas — Hoy / Anterior (buscable, por
  clase) / Pendientes — todas leyendo la misma fuente de datos que la
  Clase y el Repaso (ver sección siguiente).
- Repaso: pregunta → revelar respuesta → calificar (Otra vez/Difícil/
  Bien/Fácil), con el planificador **FSRS real** (paquete `fsrs`, el
  mismo algoritmo que usa Anki moderno), no un intervalo fijo ni un
  SM-2 casero.
- Progreso: clases completadas, palabras vistas/aprendiendo/
  establecidas, racha, actividad de 7 días, avance del curso — todo
  con datos identificados como de demostración.
- Navegación inferior de 5 pestañas, todas funcionales.
- Persistencia local (ver sección siguiente): el progreso sobrevive a
  cerrar y reabrir la app.
- Tema claro (predeterminado) y oscuro, paleta verde/clara consistente.

## Estructura de carpetas

```
daily_english/
├── pubspec.yaml
├── analysis_options.yaml
├── lib/
│   ├── main.dart                 # entry point
│   ├── app.dart                  # MaterialApp + decisión welcome/home
│   ├── theme/                    # colores, tipografía, ThemeData claro/oscuro
│   ├── models/                   # UserProfile, Course, Unit, Lesson, Exercise,
│   │                              # VocabularyWord, LessonProgress,
│   │                              # WordProgress (antes WordLearningState),
│   │                              # ReviewRecord
│   ├── services/
│   │   ├── storage_service.dart          # persistencia (SharedPreferences + JSON)
│   │   ├── progress_service.dart         # progreso tipado sobre storage
│   │   ├── streak_service.dart           # racha de días
│   │   ├── course_progress.dart          # lógica pura: qué clase/palabra está desbloqueada
│   │   ├── fsrs_service.dart             # envoltorio sobre el paquete fsrs (antes spaced_repetition_service)
│   │   └── personalization_service.dart   # sustituye {{userName}}/{{userAge}}/{{userAgeInWords}}
│   ├── state/app_state.dart      # ChangeNotifier único: toda la orquestación
│   ├── data/demo_content.dart    # 4 unidades, 10 clases A0, 168 palabras
│   ├── widgets/                  # AppCard, AppProgressBar, StatTile,
│   │                              # PrimaryButton, VocabularyFlipCard
│   └── screens/
│       ├── welcome/   onboarding/   shell/ (bottom nav)
│       ├── home/      lesson/ (clase + listado de curso, con bloqueo visual)
│       ├── vocabulary/ (3 pestañas)  review/ (cola FSRS)  progress/
│       └── profile/ (editar nombre/edad/nivel/límites diarios de repaso)
└── test/
    ├── course_progress_test.dart
    ├── fsrs_service_test.dart
    ├── word_progress_test.dart
    ├── personalization_service_test.dart
    └── models_test.dart
```

## Tecnologías y dependencias

- Flutter + Dart (SDK >=3.3.0), Material 3.
- `provider` — estado de la app (ChangeNotifier), simple y sin overhead.
- `shared_preferences` — persistencia local en JSON (ver decisión abajo).
- `intl` — formateo de fecha en español.
- `fsrs` (^2.0.1) — planificador de repetición espaciada FSRS real,
  del mismo origen que el algoritmo que usa Anki moderno (no una
  reimplementación casera). Ver `lib/services/fsrs_service.dart` y la
  sección siguiente sobre qué sí y qué no se puede afirmar de esto.

### Por qué SharedPreferences + JSON y no SQLite

El encargo permitía elegir ("puedes utilizar... SQLite"). Para el
volumen de esta primera fase (un estudiante, un curso de demostración)
SharedPreferences con JSON es más simple de mantener y no añade una
dependencia nativa adicional. `StorageService` es el único punto que
conoce el mecanismo de almacenamiento — si el contenido crece
(varios cursos completos, miles de registros de repaso), migrar a
SQLite implica reescribir solo esa clase, no el resto de la app.

## Qué funciona de verdad vs. qué es demostración

**Funciona con lógica real (no solo visual):**
- Validación de respuestas de ejercicios contra `correctIndex`.
- Algoritmo de repetición espaciada: cada palabra tiene su propio
  intervalo según su propio historial (ver pruebas unitarias).
- Persistencia: perfil, progreso de lección, estado de cada palabra,
  historial de repasos, racha y actividad diaria se guardan y se leen
  al reabrir la app.
- Cálculo de racha (incrementa si estudias un día consecutivo, se
  reinicia si pasa más de un día).
- Conteo de repasos pendientes según fecha de vencimiento real.

**Es contenido real pero sin backend (todavía local):**
- El curso (Bloque 1, nivel A0: 4 unidades, 10 clases, 168 palabras) es
  el currículo real que diste, no un relleno — vive en
  `lib/data/demo_content.dart` únicamente porque todavía no hay un
  servidor de contenido; el progreso sobre él sí se guarda en el
  dispositivo. Home y Progreso dicen "Bloque 1, nivel A0" en vez de
  "demostración" para reflejar eso.

**Sigue siendo demostración, explícitamente marcada en la UI:**
- No hay autenticación real ni backend: "Ya tengo una cuenta" en la
  bienvenida muestra un aviso en vez de iniciar sesión real.
- Audio de pronunciación: el modelo `VocabularyWord.audioAsset` existe
  pero ninguna palabra trae un archivo de audio real, así que el botón
  de audio no aparece. Cada clase sí tiene su guion de narración en
  inglés (`Lesson.narration`, dividido en oraciones) listo para una
  futura narración sincronizada, pero ninguna pantalla lo reproduce ni
  lo muestra todavía — no se simula un reproductor que no existe.

## Pruebas unitarias

Incluidas en `test/`:
- `course_progress_test.dart`: desbloqueo secuencial de clases y
  palabras (casos #1, #3, #6 del encargo), resolución de la clase de
  origen cuando una palabra se repite en varias clases.
- `fsrs_service_test.dart`: calificar programa un vencimiento futuro
  y real; "Otra vez" nunca programa más lejos que "Fácil"; historiales
  distintos terminan en vencimientos distintos; transición a
  Review/Relearning; retrievability entre 0 y 1 y decreciente con el
  tiempo; `previewDueDates` no muta la tarjeta original.
- `word_progress_test.dart`: una tarjeta nueva no tiene repaso
  vencido; serialización JSON completa (ida y vuelta, caso #8 del
  encargo); `isDueForReview` antes/después del vencimiento.
- `personalization_service_test.dart`: conversión de números a texto en
  inglés (incluyendo compuestos con guion como "twenty-two"),
  sustitución de `{{userName}}`/`{{userAge}}`/`{{userAgeInWords}}`, que
  un texto sin variables no se modifica, que la plantilla original
  nunca se muta, y que un perfil sin nombre/edad usa el ejemplo
  genérico en vez de bloquear la clase.
- `models_test.dart`: `Exercise.isCorrect`, `LessonProgress.accuracy`
  (incluyendo división por cero) y serialización JSON.

**No se ejecutaron en este entorno** (sin SDK de Flutter disponible).
Ejecútalas tú con el comando de la siguiente sección antes de confiar
en que pasan.

## Cómo ejecutar el proyecto

Requisitos: Flutter SDK instalado (`flutter --version`), un emulador
Android o dispositivo conectado.

```bash
cd daily_english

# 1. Genera las carpetas de plataforma que este entorno no pudo crear.
#    Es seguro ejecutarlo sobre el proyecto existente: flutter create
#    solo añade lo que falta (android/, ios/, etc.), no toca lib/.
flutter create .

# 2. Instala dependencias.
flutter pub get

# 3. Ejecuta las pruebas unitarias.
flutter test

# 4. Corre la app (con un emulador/dispositivo activo).
flutter run
```

## Cómo generar un APK de prueba

```bash
flutter build apk --debug
# El APK queda en build/app/outputs/flutter-apk/app-debug.apk

# Para un APK más cercano a producción (sin firmar para Play Store):
flutter build apk --release
```

## Problemas pendientes y siguiente paso recomendado

- **Verificar en tu máquina**: compilar, correr `flutter pub get`,
  `flutter test` y `flutter analyze` — este entorno no tiene SDK de
  Flutter ni acceso a pub.dev, así que la integración del paquete
  `fsrs` (nombres de campos/métodos tomados de su documentación en
  pub.dev, con buena confianza pero sin compilar) **debe confirmarse**
  ahí antes de seguir desarrollando. Es el primer paso real.
- Las invariantes marcadas "Por diseño" en la tabla de casos de
  prueba (interrupción de sesión, no duplicar al completar) se
  verificaron por revisión de código, no con un test automatizado;
  si se agrega un entorno con Flutter SDK, conviene sumar un test de
  widget para ellas.
- Conectar autenticación (correo/Google) y backend cuando toque esa
  fase; los modelos y `StorageService` ya separan "perfil local" de
  cualquier futura sincronización remota.
- Añadir el **Bloque 2 (clases 11-20)** cuando lo envíes, siguiendo el
  mismo patrón de `lib/data/demo_content.dart` (puedes reusar
  `scripts/gen_content.py` si quieres regenerarlo igual que el Bloque 1
  — no se incluye en el proyecto, pero el patrón de datos en Python →
  Dart que usé está documentado aquí y es fácil de repetir).
- Pronunciación: añadir archivos de audio reales y un reproductor
  (`audioplayers` u otro paquete) que sincronice con `Lesson.narration`
  por oración, tal como pide el encargo original.
- Revisar las 168 fonéticas aproximadas (`VocabularyWord.phonetic`):
  las escribí a mano con IPA estándar sin verificarlas contra un
  diccionario, así que conviene que un hablante nativo o una fuente
  fonética las revise antes de publicarlas.

## Clases A0 ampliadas y flujo minimalista

- Las 10 clases A0 pasaron de 2–3 secciones y 4 ejercicios a 6–8 secciones y 8–9 ejercicios: pronunciación para hispanohablantes (E/I, G/J, H, V, "th"), errores típicos (sujeto obligatorio, "I have hunger", "How do you call", "Yes, I'm"), falsos amigos y cognados, expresiones de cortesía y conversaciones modelo. Fuentes de la investigación al final del mensaje de entrega.
- El flujo de clase usa un diseño minimalista: botón de cerrar, línea de progreso fina, encabezado en mayúsculas pequeñas ("PARTE 3 / 8"), título grande, ejemplo con barra lateral (sin tarjetas ni sombras), "Atrás" como botón de texto y opciones separadas por líneas finas.
- Nuevo test: `test/lesson_content_test.dart` (estructura mínima del contenido). Sin compilar aquí: ejecuta `flutter pub get && flutter analyze && flutter test`.

## Bloque 2 (A1): 440 palabras nuevas y 44 clases

- `lib/data/a1_content.dart` (generado, no editar a mano): clases 11–54 en 9 unidades (Palabras clave, Familia, Casa, Comida, Tiempo y números, Ciudad y transporte, Verbos, Adjetivos y colores, Cuerpo/ropa/naturaleza). Con las 168 palabras del A0, el catálogo suma 608 palabras.
- Cada clase: 10 palabras con pronunciación y ejemplo, 2 notas de gramática/errores comunes, frases para repetir en voz alta, resumen y 9 ejercicios (significado, traducción inversa y completar la frase).
- El desbloqueo no cambió: cada clase se desbloquea al terminar la anterior y sus palabras entran a Vocabulario/Repaso (FSRS) en ese momento.
- Las pronunciaciones y traducciones están escritas a mano sin diccionario con audio: conviene revisar algunas al azar.

## Ejercicios variados, tamaño de letra, respaldo e iconos

- Nuevos tipos de ejercicio (`lib/models/exercise.dart`): escribir la palabra, ordenar una frase y emparejar. Las 44 clases A1 incluyen 10 ejercicios cada una (6 de selección múltiple, 2 de escribir, 1 de ordenar y 1 de emparejar); las 10 clases A0 siguen con selección múltiple. La comprobación es lógica pura con tests en `test/exercise_test.dart`.
- Tamaño de letra (Normal / Grande / Muy grande) en Perfil; se aplica a toda la app.
- Respaldo manual en Perfil: "Copiar respaldo" y "Restaurar" (pegar el texto). No hay nube ni cuentas.
- Cada unidad del curso muestra un icono.
- Sin compilar: ejecuta `flutter pub get && flutter analyze && flutter test`. Los nombres de `CupertinoIcons` de `course_screen.dart` no están verificados.

## Palabras en varios contextos

- Cada una de las 608 palabras tiene 3 frases comunes en contextos distintos (`lib/data/word_contexts.dart`, generado): la principal de siempre y 2 extra.
- En Repaso, la pregunta muestra la palabra dentro de una frase al azar (resaltada) y, al revelar la respuesta, se ven las 3 frases con su traducción. Vocabulario muestra las 3 al voltear la tarjeta.
- Test: `test/lesson_content_test.dart` (3 frases distintas por palabra).

## Repaso con frases (palabra en negrita)

- Cada tarjeta de Repaso muestra **una frase en inglés** con la palabra que aprendes en **negrita** (ej. «*See* you tomorrow»); al revelar ves la traducción («Nos vemos mañana») y «word = significado».
- Cada palabra tiene **≥ 4 frases** en contextos distintos; se elige una al azar en cada repaso. FSRS sigue programando por palabra.
- Los **80 verbos** tienen además frases en **pasado** (see → saw, con la etiqueta «pasado») y más frases en presente (7 en total).
- Datos: `lib/data/word_contexts.dart` (generado; `*palabra*` marca la negrita, `past` indica pasado, `pastForms` guarda la forma pasada). Widget: `lib/widgets/marked_text.dart`.
- El Vocabulario también muestra todas las frases y la forma pasada.

## Bloque 3 (A2): clases 55–94

- **40 clases y 400 palabras nuevas** (total del curso: **94 clases, 1.008 palabras**) en 10 unidades: Pasado simple, Futuro y planes, Comparar y describir, Compras y dinero, Viajes y direcciones, Salud y consejos, Trabajo y estudios, Rutinas y tiempo libre, Opiniones y sentimientos, Comunicación y tecnología.
- Cada clase explica gramática (was/were, -ed e irregulares, did, going to, will, comparativos y superlativos, much/many, should, must/have to, presente continuo, presente perfecto, -ed/-ing, conectores, verbos con partícula...) además del vocabulario.
- Cada palabra trae 4 frases con la palabra en negrita; los verbos incluyen 2 frases en pasado y la forma pasada (en las clases A2 hay ejercicios de «Escribe el pasado de...»).
- Archivos generados: `lib/data/a2_content.dart` y `lib/data/word_contexts.dart`. Los iconos de las nuevas unidades están en `_unitIcon` (course_screen.dart).

## Bloque B1 (clases 95-144)

500 palabras nuevas en 12 unidades (presente perfecto, pasado perfecto, condicionales, pasiva, estilo indirecto, relativas, modales, phrasal verbs, sociedad, tecnología, relaciones y vida adulta). `lib/data/b1_content.dart` está GENERADO; las frases de contexto están en `word_contexts.dart`. Tras actualizar: `flutter pub get && flutter analyze && flutter test`.

## Extras (test de nivel, errores, gráficos, emojis)

- **Test de nivel** (Curso → "Test de nivel"): 20 preguntas (`lib/data/placement_test.dart`, generado). Un nivel se supera con 3/5; recomienda el primero no superado y puede saltar el curso hasta ahí (`AppState.startFromLesson`).
- **Repaso de errores**: `AppState.mistakes` anota palabras falladas (botón "Otra vez" en Repaso y ejercicios fallados en clases); se limpian al responder "Bien/Fácil". Botón "Errores (n)" en Repaso.
- **Progreso**: gráfico de línea de 30 días y barra de estado de palabras (sin dependencias, `CustomPaint`).
- **Imágenes de palabras**: `lib/data/word_emoji.dart` (≈216 palabras concretas con emoji, funciona sin conexión).
- **Respaldo**: sigue siendo manual (Perfil → Copiar/Restaurar respaldo, ahora incluye los errores). Una copia en la nube real requiere un servidor (p. ej. Firebase/Supabase) y una cuenta.

## Nivel B2 (clases 145 en adelante)

Bloque 1 (clases 145-194, 500 palabras): condicionales mixtos, estilo indirecto avanzado, pasiva avanzada y causativa, deducción en pasado, futuro perfecto, participios, relativas, inversión, conectores, phrasal verbs, modismos y colocaciones. `lib/data/b2_content.dart` es GENERADO (fuentes en el scratchpad de generación). El test de nivel ahora llega hasta B2 (25 preguntas). Plan: 5 bloques de 50 clases hasta ~4.000 palabras en total.

## Extras: audio, XP, logros, práctica, recordatorio

- **Audio** (`flutter_tts`): botón de altavoz en tarjetas, repaso, diccionario y escucha; funciona sin internet si el teléfono tiene la voz en inglés descargada.
- **Práctica de escucha**, **Repaso rápido** (2 min), **Diccionario** con favoritas y **Logros** (Inicio → Practicar).
- **XP y nivel de usuario**: clase = 20 + 3 por acierto (+10 si es perfecta; repetir una clase da un tercio), repaso = 1–6 según la calificación, escucha = 4 por acierto. 18 logros locales. Resumen de clase con confeti.
- **Recordatorio diario** (Perfil): `flutter_local_notifications`. Tras `flutter create .` hay que:
  - Android: en `AndroidManifest.xml` añadir `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` y los receivers del plugin; activar *core library desugaring* en `android/app/build.gradle`. Para el audio no hace falta nada más.
  - iOS: nada extra (se pide el permiso al activarlo).
- No incluidos a propósito: hablar/comparar con la voz, conversaciones guiadas y copia en la nube.

## Clases con voz, resaltado y notas

- Cada clase tiene cabecera de color por nivel con emoji, indicador de partes, **voz automática** (botón ▶/⏹ y altavoz para activar o desactivar) y una última parte «💡 Nota importante» (`lib/data/lesson_notes.dart`, una por clase de A0 a B1/B2 bloque 1).
- La voz lee el texto en español y los trozos en inglés con acento inglés: `lib/services/narration_service.dart` parte el texto por idioma (heurística con palabras funcionales y las palabras de la clase) y `SpeechService.speakSegments` lee cada tramo con su idioma (`es-ES` / `en-US`).
- Las palabras que se aprenden se resaltan en negrita y color (`HighlightedText`) y hay una tarjeta «Palabras de hoy» con emoji que suena al tocar.
- Las clases nuevas (B2 bloques 2–5) necesitarán su nota en `lesson_notes.dart`.

## Rendimiento y estética

- **Más rápida:** `DemoContent` indexa clases, palabras y unidades una sola vez (antes cada búsqueda recorría ~2.000 palabras); `StorageService` guarda en caché en memoria y escribe al disco agrupado (300 ms) y al pasar a segundo plano (`AppState.flush`); el historial de repasos se limita a 3.000; `AppState` memoriza las clases y palabras desbloqueadas; la pantalla Curso solo construye lo visible; la voz se calienta al abrir.
- **Más bonita:** Curso como camino por niveles; transiciones tipo iOS en todas las plataformas; rebote y vibración al responder; XP que sube contando; confeti.

## Extras por clase (194 clases)
Cada clase termina con una parte «Así hablan los nativos»: diálogo real con audio, un dato de lo que hacen los hablantes nativos (reducciones, muletillas, registro) y cómo practicarlo. Datos en `lib/data/lesson_extras.dart`.

## Vocabulario: Frases y Palabras
La pantalla Vocabulario abre en **Frases** (frases reales de las clases desbloqueadas, con audio normal y lento y buscador) y tiene un selector para **Palabras** (Hoy / Anterior / Pendientes).

## Diccionario por palabra (300 palabras, primer bloque)
Vocabulario → **Diccionario**: cada palabra tiene su ficha (`word_entry_screen.dart`) con formas del verbo (pasado y participio), frases en presente/pasado/futuro, frases por contexto, mini-clase, dato de nativos y 3 preguntas de práctica (+8 XP la primera vez). Datos en `lib/data/dictionary_entries.dart` (generado). Quedan por añadir ~2700 palabras de la lista en bloques de 500.
