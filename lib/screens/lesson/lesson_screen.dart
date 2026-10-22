import 'dart:math';

import '../../services/practice_log.dart';
import '../../services/feedback_service.dart';
import 'package:flutter/material.dart';
import '../../widgets/motion.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../data/lesson_notes.dart';
import '../../data/lesson_extras.dart';
import '../../data/word_contexts.dart';
import '../../data/word_emoji.dart';
import '../../services/narration_service.dart';
import '../../services/speech_service.dart';
import '../../theme/lesson_style.dart';
import '../../widgets/highlighted_text.dart';
import '../../widgets/marked_text.dart';
import '../../widgets/speak_button.dart';
import '../../models/exercise.dart';
import '../../models/lesson.dart';
import '../../services/game_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/confetti_burst.dart';
import '../../widgets/primary_button.dart';
import '../../theme/app_icons.dart';

/// Pantalla de clase: explicación por secciones (una a la vez, con
/// Siguiente/Atrás) + ejercicios de selección múltiple, uno por pantalla.
/// La corrección se decide SIEMPRE comparando el índice elegido con
/// `exercise.correctIndex` (ver models/exercise.dart) — nunca una
/// animación decorativa sin lógica real detrás.
class LessonScreen extends StatefulWidget {
  final Lesson lesson;
  const LessonScreen({super.key, required this.lesson});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

enum _LessonStage { explanation, exercises, summary }

class _LessonScreenState extends State<LessonScreen> {
  _LessonStage _stage = _LessonStage.explanation;
  // La explicación se muestra UNA sección a la vez (Siguiente / Atrás),
  // no toda junta: este es el índice de la sección visible.
  int _sectionIndex = 0;
  int _exerciseIndex = 0;
  int? _selectedOption;
  bool _answered = false;
  bool _lastCorrect = false;
  int _correctCount = 0;

  Lesson get lesson => widget.lesson;

  /// Partes de explicación: las secciones + la «nota importante» final.
  int get _partCount =>
      lesson.sections.length +
      (LessonNotes.of(lesson.id) != null ? 1 : 0) +
      (LessonExtras.of(lesson.id) != null ? 1 : 0);

  double get _overallProgress {
    final totalSteps = _partCount + lesson.exercises.length;
    if (totalSteps == 0) return 0;
    int done;
    if (_stage == _LessonStage.explanation) {
      done = _sectionIndex;
    } else if (_stage == _LessonStage.exercises) {
      done = _partCount + _exerciseIndex;
    } else {
      done = totalSteps;
    }
    return done / totalSteps;
  }

  void _startExercises() {
    setState(() => _stage = _LessonStage.exercises);
  }

  void _nextSection() {
    if (_sectionIndex < _partCount - 1) {
      setState(() => _sectionIndex++);
    } else {
      _startExercises();
    }
  }

  void _previousSection() {
    if (_sectionIndex > 0) setState(() => _sectionIndex--);
  }

  void _selectOption(int index) {
    if (_answered) return;
    setState(() {
      _selectedOption = index;
      _answered = true;
      _lastCorrect = lesson.exercises[_exerciseIndex].isCorrect(index);
      if (_lastCorrect) _correctCount++;
    });
    _lastCorrect ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    _logPractice(_lastCorrect);
    if (!_lastCorrect) _noteMistake();
  }

  /// Registra el intento para "Mi dominio" y los errores recurrentes.
  void _logPractice(bool ok) {
    final ex = lesson.exercises[_exerciseIndex];
    final ref = '${lesson.id}|${ex.id}';
    PracticeLog.instance.recordEvent('vocabulary', ok, ref: ref);
    if (ok) {
      PracticeLog.instance.clearError(ref);
    } else {
      PracticeLog.instance.recordError(ref, ErrorType.unclassified);
    }
  }

  void _noteMistake() {
    context
        .read<AppState>()
        .recordExerciseMistake(lesson, lesson.exercises[_exerciseIndex]);
  }

  /// Resultado de un ejercicio que no es de selección múltiple (escribir,
  /// ordenar o emparejar): el widget interactivo avisa cuando termina.
  void _submitResult(bool correct) {
    if (_answered) return;
    setState(() {
      _answered = true;
      _lastCorrect = correct;
      if (correct) _correctCount++;
    });
    correct ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    _logPractice(correct);
    if (!correct) _noteMistake();
  }

  Future<void> _nextExercise() async {
    if (_exerciseIndex < lesson.exercises.length - 1) {
      setState(() {
        _exerciseIndex++;
        _selectedOption = null;
        _answered = false;
        _lastCorrect = false;
      });
    } else {
      await context.read<AppState>().saveLessonResult(
            lessonId: lesson.id,
            exercisesTotal: lesson.exercises.length,
            exercisesCorrect: _correctCount,
          );
      if (!mounted) return;
      setState(() => _stage = _LessonStage.summary);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Se personaliza aquí (no en demo_content.dart): el contenido
    // original de la clase guarda variables como {{userName}} y
    // {{userAgeInWords}}, y AppState.personalize las sustituye con el
    // perfil real del alumno al mostrarlas, sin tocar el archivo de la
    // lección (ver services/personalization_service.dart).
    final appState = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.xmark, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Línea de progreso fina, sin barra gruesa ni porcentaje.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AnimatedBar(
                value: _overallProgress,
                height: 3,
                color: AppColors.primary,
              ),
            ),
            Expanded(child: _buildStage(context, appState)),
          ],
        ),
      ),
    );
  }

  Widget _buildStage(BuildContext context, AppState appState) {
    switch (_stage) {
      case _LessonStage.explanation:
        return _ExplanationView(
          lesson: lesson,
          personalize: appState.personalize,
          index: _sectionIndex,
          onNext: _nextSection,
          onBack: _previousSection,
        );
      case _LessonStage.exercises:
        return _ExerciseView(
          lesson: lesson,
          personalize: appState.personalize,
          index: _exerciseIndex,
          selected: _selectedOption,
          answered: _answered,
          lastCorrect: _lastCorrect,
          onSelect: _selectOption,
          onResult: _submitResult,
          onNext: _nextExercise,
        );
      case _LessonStage.summary:
        return _SummaryView(
          lesson: lesson,
          correct: _correctCount,
          total: lesson.exercises.length,
        );
    }
  }
}

typedef Personalizer = String Function(String template);

class _ExplanationView extends StatefulWidget {
  final Lesson lesson;
  final Personalizer personalize;
  final int index;
  final VoidCallback onNext;
  final VoidCallback onBack;
  const _ExplanationView({
    required this.lesson,
    required this.personalize,
    required this.index,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<_ExplanationView> createState() => _ExplanationViewState();
}

class _ExplanationViewState extends State<_ExplanationView> {
  bool _playing = false;
  late final List<String> _words;
  late final Set<String> _lw;
  late final String? _note;
  late final LessonExtra? _extra;

  Lesson get lesson => widget.lesson;
  int get _partCount =>
      lesson.sections.length + (_note != null ? 1 : 0) + (_extra != null ? 1 : 0);
  bool get _isExtra => _extra != null && widget.index == _partCount - 1;
  bool get _isNote =>
      _note != null && !_isExtra && widget.index >= lesson.sections.length;

  @override
  void initState() {
    super.initState();
    _note = LessonNotes.of(lesson.id);
    _extra = LessonExtras.of(lesson.id);
    final heads = <String>[];
    for (final id in lesson.wordIds) {
      final w = DemoContent.wordById(id);
      if (w == null) continue;
      heads.add(w.english);
      final past = WordContexts.pastForms[id];
      if (past != null && past.isNotEmpty) heads.add(past);
    }
    _words = heads;
    _lw = Narration.lessonWords(heads);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAuto());
  }

  @override
  void didUpdateWidget(covariant _ExplanationView old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      Narration.stop();
      _playing = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAuto());
    }
  }

  @override
  void dispose() {
    Narration.stop();
    super.dispose();
  }

  void _maybeAuto() {
    if (!mounted) return;
    if (context.read<AppState>().autoNarrate) _play();
  }

  List<NarrationSegment> _segments() {
    final p = widget.personalize;
    final out = <NarrationSegment>[];
    if (_isExtra) {
      out.add(const NarrationSegment('es', 'Así hablan los nativos.'));
      for (final d in _extra!.dialog) {
        out.add(NarrationSegment('en', MarkedText.plain(p(d.$1))));
      }
      out.addAll(Narration.segment(p(_extra!.native), _lw));
      out.add(const NarrationSegment('es', 'Cómo practicar.'));
      out.addAll(Narration.segment(p(_extra!.practice), _lw));
      return out;
    }
    if (_isNote) {
      out.add(const NarrationSegment('es', 'Nota importante.'));
      out.addAll(Narration.segment(p(_note!), _lw));
      return out;
    }
    final s = lesson.sections[widget.index];
    if (widget.index == 0) {
      out.addAll(Narration.segment(p(lesson.title), _lw));
    }
    out.addAll(Narration.segment(p(s.title), _lw));
    out.addAll(Narration.segment(p(s.body), _lw));
    if (s.exampleEn != null) out.add(NarrationSegment('en', MarkedText.plain(p(s.exampleEn!))));
    if (s.exampleEs != null) out.add(NarrationSegment('es', MarkedText.plain(p(s.exampleEs!))));
    return out;
  }

  Future<void> _play() async {
    setState(() => _playing = true);
    await Narration.playPage('${lesson.id}_${widget.index}', _segments(), onDone: () {
      if (mounted) setState(() => _playing = false);
    });
  }

  Future<void> _stop() async {
    await Narration.stop();
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = context.watch<AppState>();
    final accent = LessonStyle.color(lesson.levelCode);
    final isFirst = widget.index == 0;
    final isLast = widget.index >= _partCount - 1;
    final p = widget.personalize;

    return Column(
      children: [
        // Cabecera con degradado, emoji y controles de voz.
        Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, accent.withOpacity(0.72)],
            ),
          ),
          child: Row(
            children: [
              IconBadge(LessonStyle.emoji(lesson.title, lesson.levelCode),
                  size: 52, onDark: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${lesson.levelCode} · PARTE ${widget.index + 1} DE $_partCount',
                      style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p(lesson.title),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          height: 1.2,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _playing ? 'Detener la voz' : 'Escuchar esta parte',
                onPressed: _playing ? _stop : _play,
                icon: Icon(
                  _playing ? CupertinoIcons.stop_circle_fill : CupertinoIcons.play_circle_fill,
                  color: Colors.white,
                  size: 34,
                ),
              ),
              IconButton(
                tooltip: app.autoNarrate ? 'Voz automática: activada' : 'Voz automática: desactivada',
                onPressed: () {
                  final next = !app.autoNarrate;
                  app.setAutoNarrate(next);
                  if (!next) _stop();
                },
                icon: Icon(
                  app.autoNarrate ? CupertinoIcons.speaker_2_fill : CupertinoIcons.speaker_slash_fill,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
        // Indicador de partes.
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Row(
            children: [
              for (var i = 0; i < _partCount; i++)
                Expanded(
                  child: Container(
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i <= widget.index ? accent : theme.dividerColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0.04, 0), end: Offset.zero).animate(anim),
                child: child,
              ),
            ),
            child: ListView(
              key: ValueKey(widget.index),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              children: _isExtra
                  ? _extraChildren(theme, accent, p)
                  : _isNote
                  ? _noteChildren(theme, accent, p)
                  : _sectionChildren(theme, accent, p, isFirst),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(
            children: [
              if (!isFirst) ...[
                Expanded(child: TextButton(onPressed: widget.onBack, child: const Text('Atrás'))),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: PrimaryButton(
                  label: isLast ? 'Empezar ejercicios' : 'Siguiente',
                  trailingIcon: CupertinoIcons.forward,
                  onPressed: widget.onNext,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _sectionChildren(ThemeData theme, Color accent, Personalizer p, bool isFirst) {
    final s = lesson.sections[widget.index];
    final body = p(s.body);
    final vocabLine = RegExp(r'^(.+?)\s+/(.+?)/\s+—\s+(.+)$');
    final lines = body.split('\n').where((l) => l.trim().isNotEmpty).toList();
    return [
      Text(p(s.title),
          style: theme.textTheme.headlineMedium?.copyWith(
              fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
      const SizedBox(height: 16),
      if (isFirst && _words.isNotEmpty) ...[
        _WordsToday(lesson: lesson, accent: accent),
        const SizedBox(height: 18),
      ],
      for (final line in lines)
        Builder(builder: (context) {
          final m = vocabLine.firstMatch(line.trim());
          if (m != null) {
            return _VocabLine(
              english: m.group(1)!,
              ipa: m.group(2)!,
              spanish: m.group(3)!,
              accent: accent,
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: HighlightedText(
              line,
              words: _words,
              color: accent,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.6, fontSize: 17),
            ),
          );
        }),
      if (s.exampleEn != null) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.10),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(22),
              bottomRight: Radius.circular(22),
              bottomLeft: Radius.circular(4),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('EJEMPLO',
                        style: theme.textTheme.bodySmall?.copyWith(
                            letterSpacing: 1.2, fontWeight: FontWeight.w700, color: accent)),
                    const SizedBox(height: 6),
                    HighlightedText(
                      p(s.exampleEn!),
                      words: _words,
                      color: accent,
                      style: theme.textTheme.titleMedium?.copyWith(height: 1.4, fontSize: 19),
                    ),
                    if (s.exampleEs != null) ...[
                      const SizedBox(height: 6),
                      Text(p(s.exampleEs!), style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
                    ],
                  ],
                ),
              ),
              SpeakButton(text: MarkedText.plain(p(s.exampleEn!)), color: accent),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _extraChildren(ThemeData theme, Color accent, Personalizer p) {
    final x = _extra!;
    Widget card(String emoji, String title, Color c, Widget child) => Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: c.withOpacity(0.10),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.withOpacity(0.4), width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(AppIcons.spec(emoji).$1, size: 18, color: c),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: theme.textTheme.bodySmall?.copyWith(
                          letterSpacing: 1.3, fontWeight: FontWeight.w800, color: c)),
                ),
              ]),
              const SizedBox(height: 10),
              child,
            ],
          ),
        );
    return [
      card(
        '💬',
        'ASÍ SE USA EN LA VIDA REAL',
        accent,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final d in x.dialog)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p(d.$1),
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          Text(p(d.$2), style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    SpeakButton(text: p(d.$1), size: 20, color: accent),
                  ],
                ),
              ),
          ],
        ),
      ),
      card(
        '🗣️',
        'LO QUE HACEN LOS NATIVOS',
        AppColors.warning,
        HighlightedText(
          p(x.native),
          words: _words,
          color: accent,
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
        ),
      ),
      card(
        '🎯',
        'CÓMO PRACTICARLO',
        const Color(0xFF1B8A5A),
        Text(p(x.practice), style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
      ),
    ];
  }

  List<Widget> _noteChildren(ThemeData theme, Color accent, Personalizer p) {
    return [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.warning.withOpacity(0.14),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.warning.withOpacity(0.5), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.spec('💡').$1, size: 40, color: AppColors.warning),
            const SizedBox(height: 10),
            Text('NOTA IMPORTANTE',
                style: theme.textTheme.bodySmall?.copyWith(
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                    color: AppColors.warning)),
            const SizedBox(height: 10),
            HighlightedText(
              p(_note!),
              words: _words,
              color: accent,
              style: theme.textTheme.titleLarge?.copyWith(height: 1.45, fontSize: 21),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Text('Si recuerdas solo una cosa de esta clase, que sea esta.',
          style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
    ];
  }
}

/// Palabras de la clase como fichas con emoji; al tocar suena su pronunciación.
class _WordsToday extends StatelessWidget {
  final Lesson lesson;
  final Color accent;
  const _WordsToday({required this.lesson, required this.accent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final words = [
      for (final id in lesson.wordIds)
        if (DemoContent.wordById(id) != null) DemoContent.wordById(id)!
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PALABRAS DE HOY · toca para escuchar',
              style: theme.textTheme.bodySmall?.copyWith(
                  letterSpacing: 1.1, fontWeight: FontWeight.w700, color: accent)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in words)
                ActionChip(
                  backgroundColor: accent.withOpacity(0.12),
                  side: BorderSide.none,
                  avatar: WordEmoji.of(w.id) == null
                      ? null
                      : Icon(AppIcons.spec(WordEmoji.of(w.id)!).$1, size: 18, color: accent),
                  label: Text(w.english,
                      style: TextStyle(fontWeight: FontWeight.w800, color: accent)),
                  onPressed: () => SpeechService.instance.speak(w.english),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VocabLine extends StatelessWidget {
  final String english;
  final String ipa;
  final String spanish;
  final Color accent;
  const _VocabLine({
    required this.english,
    required this.ipa,
    required this.spanish,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: accent, width: 4)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: english,
                      style: TextStyle(
                          color: accent, fontWeight: FontWeight.w800, fontSize: 19)),
                  TextSpan(
                      text: '   /$ipa/',
                      style: theme.textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
                ])),
                Text(spanish, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          SpeakButton(text: english, color: accent),
        ],
      ),
    );
  }
}

class _ExerciseView extends StatelessWidget {
  final Lesson lesson;
  final Personalizer personalize;
  final int index;
  final int? selected;
  final bool answered;
  final bool lastCorrect;
  final ValueChanged<int> onSelect;
  final ValueChanged<bool> onResult;
  final VoidCallback onNext;

  const _ExerciseView({
    required this.lesson,
    required this.personalize,
    required this.index,
    required this.selected,
    required this.answered,
    required this.lastCorrect,
    required this.onSelect,
    required this.onResult,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exercise = lesson.exercises[index];
    final isChoice = exercise.type == ExerciseType.choice;
    final isCorrect = isChoice ? (selected != null && exercise.isCorrect(selected!)) : lastCorrect;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
            children: [
              Text(
                'EJERCICIO ${index + 1} / ${lesson.exercises.length}',
                style: theme.textTheme.bodySmall?.copyWith(
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(personalize(exercise.prompt), style: theme.textTheme.headlineMedium),
              const SizedBox(height: 28),
              if (!isChoice)
                _InteractiveExercise(
                  key: ValueKey(exercise.id),
                  exercise: exercise,
                  onResult: onResult,
                ),
              if (isChoice)
              ...List.generate(exercise.options.length, (i) {
                final isSelected = selected == i;
                Color? borderColor;
                Color? bgColor;
                IconData? trailingIcon;
                Color? iconColor;

                if (answered && isSelected) {
                  final correct = exercise.isCorrect(i);
                  borderColor = correct ? AppColors.success : AppColors.error;
                  bgColor = correct
                      ? AppColors.primaryLight
                      : AppColors.error.withOpacity(0.08);
                  trailingIcon =
                      correct ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.xmark_circle_fill;
                  iconColor = correct ? AppColors.success : AppColors.error;
                } else if (answered && i == exercise.correctIndex) {
                  borderColor = AppColors.success;
                  bgColor = AppColors.primaryLight;
                  trailingIcon = CupertinoIcons.checkmark_circle_fill;
                  iconColor = AppColors.success;
                }

                return InkWell(
                  onTap: () => onSelect(i),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: bgColor,
                      border: Border(
                        bottom: BorderSide(
                          color: borderColor ??
                              theme.dividerColor.withOpacity(0.6),
                          width: borderColor != null ? 1.6 : 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            personalize(exercise.options[i]),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                        if (trailingIcon != null)
                          Icon(trailingIcon, color: iconColor),
                      ],
                    ),
                  ),
                );
              }),
              if (answered && exercise.explanation != null) ...[
                const SizedBox(height: 20),
                Text(
                  personalize(exercise.explanation!),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
          child: PrimaryButton(
            label: answered
                ? (isCorrect ? '¡Bien! Continuar' : 'Continuar')
                : (isChoice ? 'Responde para continuar' : 'Completa el ejercicio'),
            trailingIcon: CupertinoIcons.forward,
            onPressed: answered ? onNext : null,
          ),
        ),
      ],
    );
  }
}

class _SummaryView extends StatefulWidget {
  final Lesson lesson;
  final int correct;
  final int total;
  const _SummaryView({
    required this.lesson,
    required this.correct,
    required this.total,
  });

  @override
  State<_SummaryView> createState() => _SummaryViewState();
}

class _SummaryViewState extends State<_SummaryView> {
  late final List<Achievement> _fresh;
  late final int _xp;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppState>();
    _fresh = app.takeNewAchievements();
    _xp = app.lastLessonXp;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = context.watch<AppState>();
    final pct = widget.total == 0 ? 0 : (widget.correct * 100 / widget.total).round();
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(28),
          child: ListView(
            children: [
              const SizedBox(height: 24),
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    pct >= 70 ? CupertinoIcons.rosette : CupertinoIcons.checkmark_alt,
                    color: AppColors.primary,
                    size: 44,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('¡Clase completada!',
                  style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              Row(
                children: [
                  _Stat(label: 'Aciertos', value: '${widget.correct}/${widget.total}'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Precisión', value: '$pct%'),
                  const SizedBox(width: 10),
                  _Stat(label: 'XP', value: '+$_xp', countTo: _xp),
                ],
              ),
              const SizedBox(height: 16),
              Text('Nivel de usuario ${app.userLevel}', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: app.levelProgress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(6),
                color: AppColors.primary,
              ),
              if (_fresh.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text('¡Logro desbloqueado!', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final a in _fresh)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.warning.withOpacity(0.2),
                      child: Icon(a.icon, color: AppColors.warning),
                    ),
                    title: Text(a.title),
                    subtitle: Text(a.description),
                  ),
              ],
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Volver al inicio',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        if (widget.total > 0 && widget.correct * 10 >= widget.total * 7)
          const Positioned.fill(child: ConfettiBurst()),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final int? countTo; // si no es null, el número sube contando
  const _Stat({required this.label, required this.value, this.countTo});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            countTo == null
                ? Text(value, style: theme.textTheme.titleLarge)
                : TweenAnimationBuilder<int>(
                    tween: IntTween(begin: 0, end: countTo!),
                    duration: const Duration(milliseconds: 1100),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => Text('+$v', style: theme.textTheme.titleLarge),
                  ),
            Text(label, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Ejercicios de escribir, ordenar y emparejar. Cada uno avisa UNA vez con
/// `onResult(correcto)` cuando el alumno termina; la corrección real vive
/// en `Exercise.checkText` / `checkOrder` (lógica pura, con tests).
class _InteractiveExercise extends StatefulWidget {
  final Exercise exercise;
  final ValueChanged<bool> onResult;
  const _InteractiveExercise({super.key, required this.exercise, required this.onResult});

  @override
  State<_InteractiveExercise> createState() => _InteractiveExerciseState();
}

class _InteractiveExerciseState extends State<_InteractiveExercise> {
  // typing
  final TextEditingController _text = TextEditingController();
  // order
  late List<String> _bank;
  final List<String> _chosen = [];
  // match
  late List<int> _rightOrder;
  int? _leftSelected;
  final Set<int> _matched = {};
  int _wrongPair = -1;
  int _mistakes = 0;

  bool _done = false;
  bool _ok = false;

  Exercise get ex => widget.exercise;

  @override
  void initState() {
    super.initState();
    final rnd = Random(ex.id.hashCode);
    _bank = [...ex.tokens]..shuffle(rnd);
    _rightOrder = List.generate(ex.pairs.length, (i) => i)..shuffle(rnd);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _finish(bool ok) {
    setState(() {
      _done = true;
      _ok = ok;
    });
    widget.onResult(ok);
  }

  @override
  Widget build(BuildContext context) {
    switch (ex.type) {
      case ExerciseType.typing:
        return _typing(context);
      case ExerciseType.order:
        return _order(context);
      case ExerciseType.match:
        return _match(context);
      case ExerciseType.choice:
        return const SizedBox.shrink();
    }
  }

  Widget _feedback(BuildContext context, String correctText) {
    final theme = Theme.of(context);
    final fb = (!_ok && ex.type == ExerciseType.typing && _text.text.trim().isNotEmpty)
        ? FeedbackService.checkExercise(ex, _text.text)
        : null;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.85, end: 1),
        duration: const Duration(milliseconds: 380),
        curve: Curves.elasticOut,
        builder: (_, v, child) => Transform.scale(scale: v, alignment: Alignment.centerLeft, child: child),
        child: Row(
        children: [
          Icon(
            _ok ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.xmark_circle_fill,
            color: _ok ? AppColors.success : AppColors.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _ok
                  ? '¡Correcto!'
                  : 'Respuesta: $correctText${fb == null ? '' : '\n${fb.message}'}',
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
        ),
      ),
    );
  }

  Widget _typing(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _text,
          enabled: !_done,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: 'Escribe en inglés'),
          onChanged: (_) => setState(() {}),
          onSubmitted: (v) {
            if (!_done && v.trim().isNotEmpty) _finish(ex.checkText(v));
          },
        ),
        const SizedBox(height: 12),
        if (!_done)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _text.text.trim().isEmpty ? null : () => _finish(ex.checkText(_text.text)),
              child: const Text('Comprobar'),
            ),
          ),
        if (_done) _feedback(context, (ex.answer ?? '').split('|').first),
      ],
    );
  }

  Widget _chip(BuildContext context, String label, VoidCallback? onTap, {bool filled = false}) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: filled ? AppColors.primaryLight : null,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Text(label, style: theme.textTheme.bodyLarge),
      ),
    );
  }

  Widget _order(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: theme.dividerColor)),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _chosen.length; i++)
                _chip(
                  context,
                  _chosen[i],
                  _done
                      ? null
                      : () => setState(() {
                            _bank.add(_chosen.removeAt(i));
                          }),
                  filled: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _bank.length; i++)
              _chip(
                context,
                _bank[i],
                _done
                    ? null
                    : () => setState(() {
                          _chosen.add(_bank.removeAt(i));
                        }),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (!_done)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _bank.isEmpty ? () => _finish(ex.checkOrder(_chosen)) : null,
              child: const Text('Comprobar'),
            ),
          ),
        if (_done) _feedback(context, ex.tokens.join(' ')),
      ],
    );
  }

  void _tapRight(int pairIndex) {
    if (_done || _leftSelected == null || _matched.contains(pairIndex)) return;
    final left = _leftSelected!;
    setState(() {
      if (left == pairIndex) {
        _matched.add(pairIndex);
        _wrongPair = -1;
      } else {
        _mistakes++;
        _wrongPair = pairIndex;
      }
      _leftSelected = null;
    });
    if (_matched.length == ex.pairs.length) _finish(_mistakes == 0);
  }

  Widget _match(BuildContext context) {
    final theme = Theme.of(context);
    Widget cell(String text, {required bool selected, required bool matched, required bool wrong, VoidCallback? onTap}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GestureDetector(
          onTap: matched ? null : onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: matched ? AppColors.primaryLight : null,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: matched
                    ? AppColors.success
                    : wrong
                        ? AppColors.error
                        : selected
                            ? AppColors.primary
                            : theme.dividerColor,
                width: selected || matched || wrong ? 1.6 : 1,
              ),
            ),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: matched ? AppColors.primaryDark : null,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [
                  for (var i = 0; i < ex.pairs.length; i++)
                    cell(
                      ex.pairs[i].english,
                      selected: _leftSelected == i,
                      matched: _matched.contains(i),
                      wrong: false,
                      onTap: _done ? null : () => setState(() => _leftSelected = i),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  for (final i in _rightOrder)
                    cell(
                      ex.pairs[i].spanish,
                      selected: false,
                      matched: _matched.contains(i),
                      wrong: _wrongPair == i,
                      onTap: _done ? null : () => _tapRight(i),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (_done)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _mistakes == 0 ? '¡Todo correcto!' : 'Terminaste con $_mistakes error${_mistakes == 1 ? "" : "es"}.',
              style: theme.textTheme.bodyLarge,
            ),
          ),
      ],
    );
  }
}
