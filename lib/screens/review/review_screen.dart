import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../data/word_contexts.dart';
import '../../data/word_emoji.dart';
import '../../models/review_record.dart';
import '../../models/vocabulary_word.dart';
import '../../services/fsrs_service.dart';
import '../../services/speech_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/speak_button.dart';
import '../../widgets/marked_text.dart';
import '../../theme/app_icons.dart';

/// Pantalla de Repaso: pregunta -> revelar respuesta -> calificar
/// (Otra vez / Difícil / Bien / Fácil). Cada calificación se envía a
/// `AppState.reviewWord`, que aplica el planificador FSRS real (no un
/// intervalo fijo) y persiste de inmediato — así, si el alumno cierra la
/// app a mitad de sesión, las palabras ya calificadas NO se pierden ni
/// se vuelven a preguntar, y las que faltaban siguen pendientes.
///
/// La cola se construye UNA vez al entrar (no se recalcula en cada
/// build, para no mezclar palabras recién vencidas a mitad de sesión) y
/// respeta los límites diarios configurables del perfil (ver
/// `AppState.buildReviewQueue`).
class ReviewScreen extends StatefulWidget {
  /// `true` = sesión de "Repaso de errores": solo las palabras falladas.
  final bool mistakesOnly;
  const ReviewScreen({super.key, this.mistakesOnly = false});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  bool _revealed = false;
  String? _spokenKey; // tarjeta cuya frase ya se leyó en voz alta
  List<String>? _queue;
  int _reviewedInSession = 0;
  int _againCount = 0;

  /// Frase de contexto que se muestra en la pregunta de cada palabra: se
  /// elige al azar la primera vez que aparece y se mantiene hasta calificarla,
  /// así la misma palabra se ve en contextos distintos en repasos distintos.
  final Map<String, int> _contextPick = {};
  final Random _random = Random();

  List<String> _queueFor(AppState appState) {
    return _queue ??= widget.mistakesOnly
        ? List<String>.of(appState.mistakeWordIds)
        : appState.buildReviewQueue();
  }

  Future<void> _grade(AppState appState, String wordId, fsrs.Rating rating) async {
    HapticFeedback.selectionClick();
    await appState.reviewWord(wordId, rating);
    // Fase de aprendizaje (Otra vez = 1 min, Difícil = 10 min, Bien = 15 min): la palabra
    // vuelve al final de ESTA sesión en vez de esperar al día siguiente,
    // igual que Anki muestra antes de tiempo las tarjetas que vencen en
    // minutos cuando ya no queda otra cosa por repasar.
    final updated = appState.progressForWord(wordId);
    final backSoon = updated != null &&
        updated.card.due.difference(DateTime.now()) < const Duration(minutes: 20);
    setState(() {
      _queue!.remove(wordId);
      _contextPick.remove(wordId);
      if (backSoon) _queue!.add(wordId);
      _reviewedInSession++;
      if (rating == fsrs.Rating.again) _againCount++;
      _revealed = false;
      _spokenKey = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final theme = Theme.of(context);
    final queue = _queueFor(appState);
    final totalPendingAfterSession = appState.dueReviewWordIds.length - _reviewedInSession;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.mistakesOnly ? 'Repaso de errores' : 'Repaso'),
        actions: [
          if (!widget.mistakesOnly && appState.mistakeWordIds.isNotEmpty)
            TextButton.icon(
              icon: const Icon(CupertinoIcons.exclamationmark_triangle_fill, size: 16),
              label: Text('Errores (${appState.mistakeWordIds.length})'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const ReviewScreen(mistakesOnly: true),
              )),
            ),
        ],
      ),
      body: SafeArea(
        child: queue.isEmpty
            ? _EmptyState(
                reviewedInSession: _reviewedInSession,
                againCount: _againCount,
                remainingForLater: totalPendingAfterSession > 0 ? totalPendingAfterSession : 0,
              )
            : Builder(builder: (context) {
                final wordId = queue.first;
                final word = DemoContent.wordById(wordId);
                final progress = appState.progressForWord(wordId);
                if (word == null || progress == null) {
                  // La palabra ya no existe o se bloqueó entre tanto; la
                  // saltamos en vez de romper la pantalla.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    setState(() => _queue!.remove(wordId));
                  });
                  return const SizedBox.shrink();
                }
                final isNew = progress.isNew;
                final ctxIdx = _contextPick.putIfAbsent(
                  wordId,
                  () => _random.nextInt(WordContexts.forWord(word).length),
                );
                // La frase se lee sola al aparecer la tarjeta (una vez).
                final key = '$wordId#$ctxIdx';
                if (_spokenKey != key) {
                  _spokenKey = key;
                  final all = WordContexts.forWord(word);
                  final phrase = MarkedText.plain(all[ctxIdx % all.length].en);
                  WidgetsBinding.instance.addPostFrameCallback(
                      (_) => SpeechService.instance.speak(phrase));
                }
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Pendientes: ${queue.length}',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(width: 8),
                              _NewOrReviewBadge(isNew: isNew),
                            ],
                          ),
                          Text(
                            'Repasadas: $_reviewedInSession',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 420),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, anim) {
                              // Giro 3D: la tarjeta se voltea al revelar.
                              final turn = Tween(begin: 1.5708, end: 0.0).animate(anim);
                              return AnimatedBuilder(
                                animation: turn,
                                child: child,
                                builder: (_, c) => Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.001)
                                    ..rotateY(turn.value),
                                  child: c,
                                ),
                              );
                            },
                            child: _revealed
                                ? _AnswerCard(
                                    key: ValueKey('a_$wordId#$ctxIdx'),
                                    word: word,
                                    contextIndex: ctxIdx,
                                  )
                                : _QuestionCard(
                                    key: ValueKey('q_$wordId#$ctxIdx'),
                                    word: word,
                                    contextIndex: ctxIdx,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: _revealed
                          ? _GradeButtons(
                              intervalPreview: appState.previewDueDates(wordId),
                              onGrade: (rating) => _grade(appState, wordId, rating),
                            )
                          : SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () => setState(() => _revealed = true),
                                child: const Text('Mostrar respuesta'),
                              ),
                            ),
                    ),
                  ],
                );
              }),
      ),
    );
  }
}

class _NewOrReviewBadge extends StatelessWidget {
  final bool isNew;
  const _NewOrReviewBadge({required this.isNew});

  @override
  Widget build(BuildContext context) {
    final color = isNew ? AppColors.info : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isNew ? 'Nueva' : 'En revisión',
        style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 11),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final VocabularyWord word;
  final int contextIndex;
  const _QuestionCard({super.key, required this.word, required this.contextIndex});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contexts = WordContexts.forWord(word);
    final c = contexts[contextIndex % contexts.length];
    final past = WordContexts.pastForms[word.id];
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            c.past ? 'Traduce (pasado)' : 'Traduce',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          MarkedText(
            c.en,
            style: theme.textTheme.headlineMedium!,
            boldColor: AppColors.primary,
          ),
          if (c.past && past != null) ...[
            const SizedBox(height: 14),
            Text('${word.english} → $past', style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  final VocabularyWord word;
  final int contextIndex;
  const _AnswerCard({super.key, required this.word, required this.contextIndex});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contexts = WordContexts.forWord(word);
    final c = contexts[contextIndex % contexts.length];
    final past = WordContexts.pastForms[word.id];
    final dark = theme.textTheme.bodyMedium?.copyWith(color: AppColors.primaryDark);
    return AppCard(
      padding: const EdgeInsets.all(28),
      color: AppColors.primaryLight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (WordEmoji.of(word.id) != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: IconBadge(WordEmoji.of(word.id)!, size: 84),
            ),
          MarkedText(
            c.en,
            style: theme.textTheme.titleMedium!.copyWith(color: AppColors.primaryDark),
            boldColor: AppColors.primaryDark,
          ),
          SpeakButton(text: MarkedText.plain(c.en), color: AppColors.primaryDark),
          const SizedBox(height: 8),
          Text(
            MarkedText.plain(c.es),
            style: theme.textTheme.headlineMedium?.copyWith(color: AppColors.primaryDark),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Text(
            past == null
                ? '${word.english} = ${word.spanish}'
                : '${word.english} (pasado: $past) = ${word.spanish}',
            style: dark,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _GradeButtons extends StatelessWidget {
  final Map<fsrs.Rating, DateTime> intervalPreview;
  final ValueChanged<fsrs.Rating> onGrade;
  const _GradeButtons({required this.intervalPreview, required this.onGrade});

  /// "1 min" / "10 min" / "1 día" / "6 días" — el mismo tipo de etiqueta
  /// que muestra Anki junto a cada botón, calculada con la fecha real que
  /// devolvería el planificador para esa calificación (sin aplicarla).
  String _label(fsrs.Rating rating) {
    final due = intervalPreview[rating];
    if (due == null) return '';
    return FsrsService.formatInterval(due.difference(DateTime.now()));
  }

  @override
  Widget build(BuildContext context) {
    Widget button(fsrs.Rating rating, Color color) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              minimumSize: const Size.fromHeight(58),
              padding: EdgeInsets.zero,
            ),
            onPressed: () => onGrade(rating),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(rating.label, textAlign: TextAlign.center),
                const SizedBox(height: 2),
                Text(
                  _label(rating),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        button(fsrs.Rating.again, AppColors.reviewAgain),
        button(fsrs.Rating.hard, AppColors.reviewHard),
        button(fsrs.Rating.good, AppColors.reviewGood),
        button(fsrs.Rating.easy, AppColors.reviewEasy),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final int reviewedInSession;
  final int againCount;
  final int remainingForLater;
  const _EmptyState({
    required this.reviewedInSession,
    required this.againCount,
    required this.remainingForLater,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.checkmark_seal_fill, color: AppColors.primary, size: 56),
            const SizedBox(height: 16),
            Text(
              reviewedInSession > 0
                  ? '¡Repasaste $reviewedInSession palabra'
                      '${reviewedInSession == 1 ? "" : "s"}!'
                  : 'No tienes repasos pendientes',
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            if (reviewedInSession > 0) ...[
              const SizedBox(height: 8),
              Text(
                '$againCount con "Otra vez" · '
                '${reviewedInSession - againCount} recordadas bien',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (remainingForLater > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Quedan $remainingForLater repasos vencidos para la próxima '
                'sesión (límite diario alcanzado).',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ] else if (reviewedInSession == 0) ...[
              const SizedBox(height: 8),
              Text(
                'Vuelve más tarde o visita Vocabulario para aprender '
                'palabras nuevas.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
