import 'package:fsrs/fsrs.dart' as fsrs;

/// Envuelve `package:fsrs` (publicado por open-spaced-repetition, el
/// mismo equipo/algoritmo que usa Anki moderno) en vez de reimplementar
/// a mano las fórmulas de estabilidad/dificultad/retrievability. Así
/// evitamos el riesgo de transcribir mal una constante del algoritmo y
/// afirmar una fidelidad que no se pudo validar en este entorno (no hay
/// Anki instalado aquí para comparar números lado a lado — ver
/// limitación en el README).
///
/// ## Dos fases, igual que Anki con FSRS activado
///
/// 1. **Fase de aprendizaje (pasos fijos)**: una tarjeta nueva, o una que
///    todavía no se "graduó" (estado distinto de Review), usa estos
///    intervalos fijos sin importar el historial. Hay DOS repeticiones
///    antes de pasar a días:
///    - Primera repetición (tarjeta nueva):
///      Otra vez → 1 min, Difícil → 10 min, Bien → 15 min (sigue
///      aprendiendo), Fácil → 3 días (se gradúa de inmediato).
///    - Segunda repetición (ya se repitió a los 15 min):
///      Bien → 1 día (ahora sí se gradúa a Review), Fácil → 3 días,
///      Difícil → 10 min, Otra vez → vuelve a 15 min y, al acertar con
///      Bien, pasa a 1 día.
///    Una tarjeta ya graduada que se falla ("Otra vez") vuelve a esta
///    fase (estado Relearning): 15 min y, con Bien, 1 día.
/// 2. **Fase de repaso (regla de repetición espaciada)**: una vez
///    graduada, el intervalo lo decide FSRS según la estabilidad y la
///    dificultad de ESA palabra (cada una termina con su propia fecha).
///
/// En ambas fases la estabilidad y la dificultad las calcula siempre el
/// paquete FSRS a partir de cada calificación; los pasos fijos solo
/// reemplazan la FECHA de vencimiento mientras la tarjeta aprende, para
/// que cuando se gradúe FSRS tenga ya su estado de memoria real.
///
/// También desactivamos el "fuzz" aleatorio de intervalos para que el
/// comportamiento sea determinista y las pruebas unitarias reproducibles.
class FsrsService {
  /// Intervalos fijos de la fase de aprendizaje (ver doc de la clase).
  static const Duration shortRepeat = Duration(minutes: 15);

  /// Intervalo fijo según la calificación y si la tarjeta ya hizo su
  /// repetición corta (`secondStep`: ya pasó por los 15 min o es una
  /// recaída).
  static Duration fixedStep(fsrs.Rating rating, {required bool secondStep}) {
    switch (rating) {
      case fsrs.Rating.again:
        return secondStep ? shortRepeat : const Duration(minutes: 1);
      case fsrs.Rating.hard:
        return const Duration(minutes: 10);
      case fsrs.Rating.good:
        return secondStep ? const Duration(days: 1) : shortRepeat;
      case fsrs.Rating.easy:
        return const Duration(days: 3);
    }
  }

  final fsrs.Scheduler _scheduler;

  FsrsService({double desiredRetention = 0.9})
      : _scheduler = fsrs.Scheduler(
          desiredRetention: desiredRetention,
          // Los pasos en minutos los controlamos nosotros (ver
          // `fixedSteps`); el paquete solo calcula el estado de memoria.
          learningSteps: const [],
          relearningSteps: const [],
          enableFuzzing: false,
        );

  /// ¿Esta tarjeta sigue en fase de aprendizaje (pasos fijos)? Es cierto
  /// para tarjetas nuevas (nunca calificadas) y para las que aún no se
  /// han graduado a Review (incluye las que se fallaron y están en
  /// Relearning).
  bool isInLearningPhase(fsrs.Card card) =>
      card.lastReview == null || card.state != fsrs.State.review;

  /// Aplica una calificación real y devuelve la tarjeta actualizada. [at]
  /// permite fijar la fecha en las pruebas; si se omite, usa la hora
  /// actual.
  fsrs.Card review(fsrs.Card card, fsrs.Rating rating, {DateTime? at}) {
    final reviewAt = (at ?? DateTime.now()).toUtc();
    final inLearning = isInLearningPhase(card);

    // FSRS siempre calcula el estado de memoria (estabilidad/dificultad).
    final scheduled =
        _scheduler.reviewCard(card, rating, reviewDateTime: reviewAt).card;

    final lapsed = !inLearning && rating == fsrs.Rating.again;
    if (!inLearning && !lapsed) {
      // Fase de repaso: el intervalo lo decide FSRS tal cual.
      return scheduled;
    }

    // Fase de aprendizaje o recaída: pasos fijos. `step` 1 = ya hizo la
    // repetición de 15 min (o es una recaída): el siguiente "Bien" gradúa.
    final secondStep = lapsed || (card.step ?? 0) >= 1;
    final graduates = inLearning &&
        (rating == fsrs.Rating.easy ||
            (rating == fsrs.Rating.good && secondStep));
    final fsrs.State newState;
    int newStep;
    if (graduates) {
      newState = fsrs.State.review;
      newStep = 0;
    } else if (lapsed) {
      newState = fsrs.State.relearning;
      newStep = 1;
    } else {
      // Sigue aprendiendo (Learning para una nueva, Relearning para una
      // recaída). "Bien" en la primera repetición pasa al paso 1.
      newState = card.state;
      newStep = rating == fsrs.Rating.good ? 1 : (card.step ?? 0);
    }

    return fsrs.Card(
      cardId: scheduled.cardId,
      state: newState,
      step: newStep,
      stability: scheduled.stability,
      difficulty: scheduled.difficulty,
      due: reviewAt.add(fixedStep(rating, secondStep: secondStep)),
      lastReview: scheduled.lastReview ?? reviewAt,
    );
  }

  /// Probabilidad estimada de recordar la tarjeta ahora mismo (0 a 1),
  /// según cuánto tiempo pasó desde el último repaso.
  double retrievability(fsrs.Card card, {DateTime? at}) {
    if (card.lastReview == null) return 0;
    return _scheduler.getCardRetrievability(card, currentDateTime: at?.toUtc());
  }

  /// Vista previa de "a qué fecha quedaría programada" cada una de las 4
  /// calificaciones, SIN mutar la tarjeta real — se usa para mostrar
  /// "1 min / 10 min / 15 min / 1 día / 3 días" junto a cada botón de Repaso,
  /// como en Anki.
  Map<fsrs.Rating, DateTime> previewDueDates(fsrs.Card card, {DateTime? at}) {
    final preview = <fsrs.Rating, DateTime>{};
    for (final rating in fsrs.Rating.values) {
      preview[rating] = review(_copy(card), rating, at: at).due;
    }
    return preview;
  }

  /// Texto corto para un intervalo: "1 min", "10 min", "3 h", "1 día",
  /// "6 días". Redondea al valor más cercano para que una pequeña
  /// diferencia de reloj (23 h 59 min en vez de 24 h) no cambie el texto.
  static String formatInterval(Duration d) {
    final minutes = (d.inSeconds / 60).round();
    if (minutes <= 0) return 'ahora';
    if (minutes < 60) return '$minutes min';
    final hours = (minutes / 60).round();
    if (hours < 24) return '$hours h';
    final days = (minutes / 1440).round();
    return days == 1 ? '1 día' : '$days días';
  }

  fsrs.Card _copy(fsrs.Card c) => fsrs.Card(
        cardId: c.cardId,
        state: c.state,
        step: c.step,
        stability: c.stability,
        difficulty: c.difficulty,
        due: c.due,
        lastReview: c.lastReview,
      );
}
