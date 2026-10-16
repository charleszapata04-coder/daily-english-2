import 'package:fsrs/fsrs.dart' as fsrs;

/// Etiquetas en español para las 4 calificaciones del planificador FSRS
/// (el mismo enum que usa `package:fsrs`, en vez de duplicar uno propio
/// que habría que mantener sincronizado).
extension RatingLabel on fsrs.Rating {
  String get label {
    switch (this) {
      case fsrs.Rating.again:
        return 'Otra vez';
      case fsrs.Rating.hard:
        return 'Difícil';
      case fsrs.Rating.good:
        return 'Bien';
      case fsrs.Rating.easy:
        return 'Fácil';
    }
  }
}

/// Un evento histórico de repaso de una palabra: qué se calificó, cuándo,
/// y una foto de los parámetros FSRS resultantes (estabilidad,
/// dificultad, estado y próxima fecha), pedida explícitamente para poder
/// auditar el planificador y, más adelante, reoptimizar sus parámetros
/// con el historial real del alumno. Es append-only: nunca se borra ni
/// se reescribe un registro anterior al calificar de nuevo.
class ReviewRecord {
  final String wordId;
  final DateTime reviewedAt;
  final fsrs.Rating rating;
  final double? stabilityAfter;
  final double? difficultyAfter;
  final DateTime dueAfter;
  final fsrs.State stateAfter;

  const ReviewRecord({
    required this.wordId,
    required this.reviewedAt,
    required this.rating,
    required this.dueAfter,
    required this.stateAfter,
    this.stabilityAfter,
    this.difficultyAfter,
  });

  Map<String, dynamic> toJson() => {
        'wordId': wordId,
        'reviewedAt': reviewedAt.toIso8601String(),
        'rating': rating.name,
        'stabilityAfter': stabilityAfter,
        'difficultyAfter': difficultyAfter,
        'dueAfter': dueAfter.toIso8601String(),
        'stateAfter': stateAfter.name,
      };

  factory ReviewRecord.fromJson(Map<String, dynamic> json) => ReviewRecord(
        wordId: json['wordId'] as String,
        reviewedAt: DateTime.parse(json['reviewedAt'] as String),
        rating: fsrs.Rating.values.firstWhere(
          (g) => g.name == json['rating'],
          orElse: () => fsrs.Rating.good,
        ),
        stabilityAfter: (json['stabilityAfter'] as num?)?.toDouble(),
        difficultyAfter: (json['difficultyAfter'] as num?)?.toDouble(),
        dueAfter: DateTime.tryParse(json['dueAfter'] as String? ?? '') ?? DateTime.now(),
        stateAfter: fsrs.State.values.firstWhere(
          (s) => s.name == json['stateAfter'],
          orElse: () => fsrs.State.learning,
        ),
      );
}
