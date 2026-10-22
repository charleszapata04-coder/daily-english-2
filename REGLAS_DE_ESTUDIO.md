# Reglas de las funciones de práctica (Daily English)

Todo funciona sin Internet. Nada de esto se ha compilado todavía:
ejecuta `flutter pub get && flutter analyze && flutter test`.

## Dónde está
- Inicio → "Práctica extra" (lectura, escucha de frases, escribir, pronunciación) y "Mi dominio".
- Lógica: `lib/services/` (`answer_matcher`, `feedback_service`, `practice_log`, `assessment_service`).
- Datos: `lib/data/passages.dart`, `production_prompts.dart`, `pronunciation_data.dart`.
- Pantallas: `lib/screens/practice/`.

## Corrección (F)
- Las respuestas escritas aceptan contracciones (I'm = I am; can't = cannot = can not) y varias respuestas válidas separadas por `|`.
- Clasificación del error: ortografía (1–2 letras de diferencia), gramática (mismas palabras principales, falla una palabra pequeña o una terminación), vocabulario (otra palabra), comprensión (respuesta vacía). Es una aproximación por reglas, no IA.
- Al fallar un ejercicio de escribir: explicación en español, nueva oportunidad y luego la respuesta.
- Los errores se guardan por ejercicio ("clase|ejercicio") y se limpian al acertar. "Mi dominio → Practicar mis errores" los repite.

## Evaluación (G)
- **Visto**: la clase tiene progreso guardado. **Practicado**: clase completada. **Recordado**: tarjeta en Repaso con estabilidad FSRS ≥ 7 días. Ver una palabra una vez no cuenta como recordada.
- Prueba por unidad: 10 ejercicios (opción múltiple/escribir) de las clases completadas de la unidad.
- Comprobación diferida: palabras practicadas hace 7 días o más (no del diccionario), pregunta de significado.
- Exactitud por habilidad: últimos 50 intentos; solo se muestra con 5 o más intentos. Es una guía; no certifica un nivel CEFR.

## Recomendaciones
En orden, máximo 4: repasos vencidos → habilidad con exactitud < 60 % → tipo de error más frecuente → escucha/lectura sin practicar → "Vas bien".

## Lectura y escucha (B, D)
Los mismos 12 textos (A1–B1, nivel orientativo). En Escucha el texto se oculta hasta responder. Voz del sistema (TTS); si hay mp3 grabados, se pueden añadir después. La traducción es opcional.

## Producción (C)
Traducir y completar se corrigen con las reglas de arriba. Las respuestas abiertas solo se revisan por longitud mínima y palabras clave (no se corrige la gramática); el modelo se muestra después de intentar.

## Pronunciación (E)
Solo audio modelo: sonidos parecidos, acento de palabra, ritmo y entonación. No graba ni puntúa la voz. La voz sintética puede no marcar todas las diferencias.

## Datos guardados
Claves nuevas en SharedPreferences: `pl_events_v1`, `pl_errors_v1`, `pl_passages_v1`, `pl_tests_v1`. No tocan el progreso existente, así que no hace falta migrar nada.

## Repaso espaciado: pasos de aprendizaje
- Tarjeta nueva: Otra vez 1 min · Difícil 10 min · **Bien 15 min** (sigue aprendiendo) · Fácil 3 días.
- Segunda repetición: **Bien → 1 día** (se gradúa a Repaso) · Otra vez → vuelve a 15 min y luego Bien → 1 día · Difícil 10 min.
- Tarjeta ya graduada que se falla: 15 min y luego Bien → 1 día.
- Después de graduarse, los intervalos los decide FSRS.
