/// Información "de catálogo" de una palabra: independiente del progreso
/// de cualquier estudiante (eso vive en WordProgress).
class VocabularyWord {
  final String id; // identificador estable, p.ej. "w_hello"
  final String english;
  final String spanish;
  final String phonetic; // transcripción fonética simplificada
  final String exampleEn;
  final String exampleEs;
  final String? audioAsset; // ruta de asset de audio si existe

  const VocabularyWord({
    required this.id,
    required this.english,
    required this.spanish,
    required this.phonetic,
    required this.exampleEn,
    required this.exampleEs,
    this.audioAsset,
  });
}

/// Una frase de ejemplo (inglés + traducción al español).
class ExampleSentence {
  final String en;
  final String es;

  /// true si la frase usa el verbo en pasado.
  final bool past;
  const ExampleSentence(this.en, this.es, [this.past = false]);
}
