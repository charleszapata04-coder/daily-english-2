import 'package:fsrs/fsrs.dart' as fsrs;

/// Progreso REAL de UNA palabra para el estudiante, con el mismo
/// planificador que usa Anki (ver services/fsrs_service.dart): la
/// tarjeta `card` guarda sus parámetros de memoria (estabilidad,
/// dificultad, estado, próxima fecha de repaso), nunca un intervalo fijo
/// global. Esta clase es la ÚNICA fuente de progreso de vocabulario:
/// `AppState.wordProgress` la comparte entre Vocabulario, Clase y
/// Repaso, para que nunca haya colecciones separadas que puedan
/// desincronizarse.
///
/// `originLessonId` y `unlockedAt` resuelven el requisito de "clase en
/// la que se introdujo" y "fecha en que se desbloqueó": se fijan una
/// sola vez, cuando la tarjeta se crea (ver AppState._syncUnlockedWords),
/// y nunca cambian después, aunque la palabra se repita como refuerzo en
/// clases posteriores.
class WordProgress {
  final String wordId;
  final String originLessonId;
  final DateTime unlockedAt;

  /// Marcado manual ("He practicado esta palabra") en Vocabulario. No
  /// afecta al planificador FSRS: es solo una marca personal del alumno.
  final bool practiced;

  final fsrs.Card card;

  const WordProgress({
    required this.wordId,
    required this.originLessonId,
    required this.unlockedAt,
    required this.card,
    this.practiced = false,
  });

  factory WordProgress.newCard({
    required String wordId,
    required String originLessonId,
    required DateTime unlockedAt,
  }) {
    return WordProgress(
      wordId: wordId,
      originLessonId: originLessonId,
      unlockedAt: unlockedAt,
      card: fsrs.Card(cardId: wordId.hashCode),
    );
  }

  /// Nunca se ha calificado en una sesión de repaso. Abrir la tarjeta de
  /// vocabulario NUNCA cambia esto a false (ver nota en
  /// screens/vocabulary/vocabulary_screen.dart): solo calificarla en
  /// Repaso la convierte en "en revisión".
  bool get isNew => card.lastReview == null;

  bool get isLearningOrRelearning =>
      !isNew && card.state != fsrs.State.review;

  /// Heurística propia de la UI (FSRS en sí no tiene esta categoría):
  /// una palabra "establecida" es una tarjeta en estado Review con
  /// estabilidad alta, es decir, que el planificador espera que se
  /// recuerde por semanas sin repasar.
  bool get isEstablished =>
      card.state == fsrs.State.review && (card.stability ?? 0) >= 21;

  bool isDueForReview(DateTime now) =>
      !isNew && !card.due.isAfter(now);

  WordProgress copyWith({fsrs.Card? card, bool? practiced}) {
    return WordProgress(
      wordId: wordId,
      originLessonId: originLessonId,
      unlockedAt: unlockedAt,
      card: card ?? this.card,
      practiced: practiced ?? this.practiced,
    );
  }

  Map<String, dynamic> toJson() => {
        'wordId': wordId,
        'originLessonId': originLessonId,
        'unlockedAt': unlockedAt.toIso8601String(),
        'practiced': practiced,
        'card': {
          'cardId': card.cardId,
          'state': card.state.name,
          'step': card.step,
          'stability': card.stability,
          'difficulty': card.difficulty,
          'due': card.due.toIso8601String(),
          'lastReview': card.lastReview?.toIso8601String(),
        },
      };

  factory WordProgress.fromJson(Map<String, dynamic> json) {
    final cardJson = Map<String, dynamic>.from(json['card'] as Map);
    final wordId = json['wordId'] as String;
    final card = fsrs.Card(
      cardId: cardJson['cardId'] as int? ?? wordId.hashCode,
      state: fsrs.State.values.firstWhere(
        (s) => s.name == cardJson['state'],
        orElse: () => fsrs.State.learning,
      ),
      step: cardJson['step'] as int?,
      stability: (cardJson['stability'] as num?)?.toDouble(),
      difficulty: (cardJson['difficulty'] as num?)?.toDouble(),
      due: DateTime.tryParse(cardJson['due'] as String? ?? '') ?? DateTime.now(),
      lastReview: cardJson['lastReview'] != null
          ? DateTime.tryParse(cardJson['lastReview'] as String)
          : null,
    );
    return WordProgress(
      wordId: wordId,
      originLessonId: json['originLessonId'] as String? ?? '',
      unlockedAt:
          DateTime.tryParse(json['unlockedAt'] as String? ?? '') ?? DateTime.now(),
      practiced: json['practiced'] as bool? ?? false,
      card: card,
    );
  }
}
