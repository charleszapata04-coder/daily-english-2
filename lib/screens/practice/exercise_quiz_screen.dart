import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../services/feedback_service.dart';
import '../../services/practice_log.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';

/// Corredor genérico de ejercicios (opción múltiple y escribir) usado por
/// las pruebas de unidad, la comprobación diferida y "practicar mis
/// errores". Pide primero la respuesta (sin mostrar la solución); si el
/// alumno falla un ejercicio de escribir, le explica el error en español
/// y le da UNA nueva oportunidad antes de mostrar la respuesta.
class ExerciseQuizScreen extends StatefulWidget {
  final String title;
  final List<Exercise> exercises;
  final String skill; // vocabulary, grammar...

  /// Referencia para guardar/limpiar errores ("lessonId|exerciseId"), o
  /// null si el ejercicio no debe registrarse como error recurrente.
  final String? Function(Exercise e)? refOf;

  /// Se llama al terminar con (aciertos a la primera, total).
  final Future<void> Function(int correct, int total)? onFinished;

  const ExerciseQuizScreen({
    super.key,
    required this.title,
    required this.exercises,
    this.skill = 'vocabulary',
    this.refOf,
    this.onFinished,
  });

  @override
  State<ExerciseQuizScreen> createState() => _ExerciseQuizScreenState();
}

class _ExerciseQuizScreenState extends State<ExerciseQuizScreen> {
  int _i = 0;
  int _correct = 0;
  bool _revealed = false; // ya se muestra la respuesta final
  bool _wasRight = false;
  int _attempts = 0;
  int? _picked;
  FeedbackResult? _fb;
  bool _finished = false;
  final _text = TextEditingController();

  Exercise get _ex => widget.exercises[_i];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _log(bool firstTryOk, ErrorType? type) async {
    final ref = widget.refOf?.call(_ex);
    await PracticeLog.instance
        .recordEvent(widget.skill, firstTryOk, ref: ref ?? _ex.id);
    if (ref != null) {
      if (firstTryOk) {
        await PracticeLog.instance.clearError(ref);
      } else {
        await PracticeLog.instance
            .recordError(ref, type ?? ErrorType.unclassified);
      }
    }
  }

  void _pick(int idx) {
    if (_revealed) return;
    final ok = _ex.isCorrect(idx);
    setState(() {
      _picked = idx;
      _revealed = true;
      _wasRight = ok;
      if (ok) _correct++;
    });
    _log(ok, ok ? null : ErrorType.vocabulary);
  }

  void _submitText() {
    if (_revealed || _text.text.trim().isEmpty) return;
    final fb = FeedbackService.checkExercise(_ex, _text.text);
    _attempts++;
    if (fb.correct) {
      setState(() {
        _fb = fb;
        _revealed = true;
        _wasRight = true;
        if (_attempts == 1) _correct++;
      });
      _log(_attempts == 1, null);
    } else if (_attempts == 1) {
      setState(() => _fb = fb); // primera falla: explicar y dejar reintentar
      _log(false, fb.type);
    } else {
      setState(() {
        _fb = fb;
        _revealed = true;
        _wasRight = false;
      });
    }
  }

  void _giveUp() {
    final fb = FeedbackService.checkExercise(_ex, _text.text);
    setState(() {
      _fb = fb;
      _revealed = true;
      _wasRight = false;
    });
    if (_attempts == 0) _log(false, fb.type);
  }

  Future<void> _next() async {
    if (_i < widget.exercises.length - 1) {
      setState(() {
        _i++;
        _revealed = false;
        _wasRight = false;
        _attempts = 0;
        _picked = null;
        _fb = null;
        _text.clear();
      });
    } else {
      await widget.onFinished?.call(_correct, widget.exercises.length);
      if (mounted) setState(() => _finished = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.exercises.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: const Center(child: Text('No hay ejercicios disponibles todavía.')),
      );
    }
    if (_finished) {
      final total = widget.exercises.length;
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$_correct de $total a la primera',
                    style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  _correct * 10 >= total * 8
                      ? 'Muy bien. Esto indica buen dominio de este contenido.'
                      : _correct * 10 >= total * 6
                          ? 'Bien, pero repasa lo que fallaste.'
                          : 'Hay que repasar este contenido antes de seguir.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Terminar')),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          LinearProgressIndicator(
              value: (_i + (_revealed ? 1 : 0)) / widget.exercises.length),
          const SizedBox(height: 18),
          Text('Pregunta ${_i + 1} de ${widget.exercises.length}',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Text(_ex.prompt, style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          if (_ex.type == ExerciseType.choice) ..._choices(theme) else ..._typing(theme),
          if (_revealed) ...[
            const SizedBox(height: 16),
            _result(theme),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _next,
              child: Text(_i < widget.exercises.length - 1 ? 'Siguiente' : 'Ver resultado'),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _choices(ThemeData theme) {
    return [
      for (var k = 0; k < _ex.options.length; k++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            onTap: _revealed ? null : () => _pick(k),
            color: !_revealed
                ? null
                : k == _ex.correctIndex
                    ? AppColors.success.withOpacity(0.15)
                    : k == _picked
                        ? AppColors.error.withOpacity(0.15)
                        : null,
            child: Text(_ex.options[k], style: theme.textTheme.bodyLarge),
          ),
        ),
    ];
  }

  List<Widget> _typing(ThemeData theme) {
    return [
      TextField(
        controller: _text,
        enabled: !_revealed,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(hintText: 'Escribe en inglés'),
        onSubmitted: (_) => _submitText(),
      ),
      const SizedBox(height: 10),
      if (!_revealed)
        Row(children: [
          FilledButton(
              onPressed: _submitText,
              child: Text(_attempts == 0 ? 'Comprobar' : 'Intentar de nuevo')),
          const SizedBox(width: 10),
          if (_attempts > 0)
            TextButton(onPressed: _giveUp, child: const Text('Ver respuesta')),
        ]),
      if (!_revealed && _fb != null && !_fb!.correct) ...[
        const SizedBox(height: 12),
        Text(_fb!.message, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 4),
        Text('Tipo de error: ${_fb!.type?.label ?? ''}',
            style: theme.textTheme.bodySmall),
      ],
    ];
  }

  Widget _result(ThemeData theme) {
    final answer = _ex.type == ExerciseType.choice
        ? _ex.options[_ex.correctIndex]
        : (_ex.answer ?? '').split('|').first;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          _wasRight ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.xmark_circle_fill,
          color: _wasRight ? AppColors.success : AppColors.error,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _wasRight
                ? '¡Correcto!'
                : 'Respuesta: $answer'
                    '${_ex.explanation == null ? '' : '\n${_ex.explanation}'}',
            style: theme.textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}
