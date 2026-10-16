import 'exercise.dart';

class ExplanationSection {
  final String title;
  final String body;
  final String? exampleEn;
  final String? exampleEs;

  const ExplanationSection({
    required this.title,
    required this.body,
    this.exampleEn,
    this.exampleEs,
  });
}

/// Una clase/lección del curso. `wordIds` referencia las palabras nuevas
/// del día por id estable (ver models/vocabulary_word.dart).
///
/// `narration` guarda el guion de narración en inglés, dividido en
/// oraciones/párrafos, pensado para sincronizarse más adelante con audio
/// narrado (el alumno podría pausar, repetir y continuar desde ahí). Por
/// ahora es solo texto: no hay reproductor de audio implementado, así que
/// ninguna pantalla lo muestra todavía — se deja listo para esa fase
/// futura en vez de simular una función que no existe.
class Lesson {
  final String id;
  final String title;
  final String levelCode; // "A0", "A1", "A2"
  final String unitId;
  final String objective;
  final List<ExplanationSection> sections;
  final List<Exercise> exercises;
  final List<String> wordIds;
  final List<String> narration;

  const Lesson({
    required this.id,
    required this.title,
    required this.levelCode,
    required this.unitId,
    required this.objective,
    required this.sections,
    required this.exercises,
    required this.wordIds,
    this.narration = const [],
  });
}
