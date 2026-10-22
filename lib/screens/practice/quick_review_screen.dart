import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../models/vocabulary_word.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/primary_button.dart';
import '../../services/speech_service.dart';
import '../../widgets/speak_button.dart';

/// Repaso rápido: 2 minutos con cuenta atrás. Si hay palabras vencidas
/// se usan esas (y cada respuesta sí cuenta para el algoritmo FSRS); si
/// no hay, se practican palabras al azar sin tocar el calendario.
class QuickReviewScreen extends StatefulWidget {
  const QuickReviewScreen({super.key});

  @override
  State<QuickReviewScreen> createState() => _QuickReviewScreenState();
}

class _QuickReviewScreenState extends State<QuickReviewScreen> {
  static const int _seconds = 120;
  List<VocabularyWord> _queue = [];
  bool _schedule = false;
  int _i = 0;
  int _known = 0;
  int _seen = 0;
  bool _revealed = false;
  int _spokenIndex = -1; // tarjeta cuya palabra ya se leyó en voz alta
  int _left = _seconds;
  Timer? _timer;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    final app = context.read<AppState>();
    final due = app.dueWordIds;
    final List<String> ids;
    if (due.isNotEmpty) {
      ids = List<String>.of(due);
    } else {
      ids = app.unlockedWordIds.toList()..shuffle(Random());
    }
    final words = <VocabularyWord>[];
    for (final id in ids) {
      final w = DemoContent.wordById(id);
      if (w != null) words.add(w);
    }
    _timer?.cancel();
    setState(() {
      _queue = words;
      _schedule = due.isNotEmpty;
      _i = 0;
      _known = 0;
      _seen = 0;
      _revealed = false;
      _spokenIndex = -1;
      _left = _seconds;
      _done = words.isEmpty;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_left <= 1) {
        _finish();
      } else {
        setState(() => _left--);
      }
    });
  }

  Future<void> _finish() async {
    _timer?.cancel();
    setState(() {
      _done = true;
      _left = 0;
    });
    if (!_schedule && _known > 0) {
      await context.read<AppState>().awardXp(_known * 2);
    }
  }

  Future<void> _answer(bool knew) async {
    final w = _queue[_i];
    final app = context.read<AppState>();
    setState(() {
      _seen++;
      if (knew) _known++;
    });
    if (_schedule) {
      await app.reviewWord(w.id, knew ? fsrs.Rating.good : fsrs.Rating.again);
    }
    if (!mounted) return;
    if (_i + 1 >= _queue.length) {
      await _finish();
    } else {
      setState(() {
        _i++;
        _revealed = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Repaso rápido')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: _done ? _results(theme) : _card(theme),
        ),
      ),
    );
  }

  Widget _card(ThemeData theme) {
    if (_queue.isEmpty) return const SizedBox.shrink();
    final w = _queue[_i];
    // La palabra se lee sola al aparecer la tarjeta (una vez).
    if (_spokenIndex != _i) {
      _spokenIndex = _i;
      final text = w.english;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => SpeechService.instance.speak(text));
    }
    final mm = (_left ~/ 60).toString();
    final ss = (_left % 60).toString().padLeft(2, '0');
    return Column(
      children: [
        Row(
          children: [
            Text('$mm:$ss', style: theme.textTheme.titleLarge),
            const Spacer(),
            Text(_schedule ? 'Palabras vencidas' : 'Práctica libre', style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: _left / _seconds,
          minHeight: 6,
          borderRadius: BorderRadius.circular(6),
          color: AppColors.primary,
        ),
        const Spacer(),
        AppCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Text(w.english, style: theme.textTheme.headlineMedium, textAlign: TextAlign.center),
              SpeakButton(text: w.english, size: 30),
              const SizedBox(height: 12),
              if (_revealed)
                Text(w.spanish,
                    style: theme.textTheme.titleLarge?.copyWith(color: AppColors.primary),
                    textAlign: TextAlign.center)
              else
                Text('¿Qué significa?', style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
        const Spacer(),
        if (!_revealed)
          PrimaryButton(label: 'Mostrar respuesta', onPressed: () => setState(() => _revealed = true))
        else
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _answer(false),
                  child: const Padding(padding: EdgeInsets.all(14), child: Text('No la sabía')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => _answer(true),
                  child: const Padding(padding: EdgeInsets.all(14), child: Text('La sabía')),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _results(ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('¡Tiempo!', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 10),
        Text('Repasaste $_seen palabras · $_known acertadas', style: theme.textTheme.bodyLarge),
        if (!_schedule && _known > 0) ...[
          const SizedBox(height: 6),
          Text('+${_known * 2} XP',
              style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primary)),
        ],
        const SizedBox(height: 28),
        PrimaryButton(label: 'Otra ronda de 2 min', onPressed: _start),
        const SizedBox(height: 10),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Volver')),
      ],
    );
  }
}
