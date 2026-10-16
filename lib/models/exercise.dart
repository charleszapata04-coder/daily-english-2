/// Tipos de ejercicio dentro de una lección.
enum ExerciseType {
  /// Selección múltiple (la respuesta es `options[correctIndex]`).
  choice,

  /// El alumno escribe la respuesta con el teclado (`answer`).
  typing,

  /// El alumno ordena las palabras de una frase (`tokens` en orden correcto).
  order,

  /// El alumno empareja inglés con español (`pairs`).
  match,
}

/// Un par inglés/español para los ejercicios de emparejar.
class ExercisePair {
  final String english;
  final String spanish;
  const ExercisePair(this.english, this.spanish);
}

/// Ejercicio de una lección. Para `choice`, `correctIndex` es la fuente
/// de verdad: la UI nunca decide por animación, siempre compara el
/// índice elegido contra este valor (ver lesson_screen.dart). Para los
/// otros tipos, la comprobación vive en los métodos `check*` de abajo,
/// que son lógica pura (se prueban en test/exercise_test.dart).
class Exercise {
  final String id;
  final String prompt;
  final ExerciseType type;
  final List<String> options;
  final int correctIndex;
  final String? explanation;

  /// Respuesta esperada de un ejercicio `typing`. Varias respuestas
  /// aceptables se separan con "|".
  final String? answer;

  /// Palabras de la frase correcta, en orden (ejercicio `order`).
  final List<String> tokens;

  /// Pares de un ejercicio `match`.
  final List<ExercisePair> pairs;

  const Exercise({
    required this.id,
    required this.prompt,
    this.type = ExerciseType.choice,
    this.options = const [],
    this.correctIndex = 0,
    this.explanation,
    this.answer,
    this.tokens = const [],
    this.pairs = const [],
  });

  bool isCorrect(int selectedIndex) => selectedIndex == correctIndex;

  /// Quita mayúsculas, signos de puntuación y espacios repetidos para que
  /// "Apple!", " apple " y "APPLE" cuenten como la misma respuesta.
  static String normalize(String s) {
    final cleaned = s
        .toLowerCase()
        .replaceAll('’', "'")
        .replaceAll(RegExp(r"[^a-z0-9áéíóúüñ' ]"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned;
  }

  bool checkText(String input) {
    final a = answer;
    if (a == null) return false;
    final given = normalize(input);
    if (given.isEmpty) return false;
    return a.split('|').any((option) => normalize(option) == given);
  }

  bool checkOrder(List<String> chosen) {
    if (chosen.length != tokens.length) return false;
    for (var i = 0; i < tokens.length; i++) {
      if (chosen[i] != tokens[i]) return false;
    }
    return true;
  }
}
