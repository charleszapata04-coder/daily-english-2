import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/pronunciation_data.dart';
import '../../services/practice_log.dart';
import '../../services/speech_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';

/// Pronunciación SOLO con audio modelo (voz del sistema). No graba ni
/// puntúa tu voz. La voz sintética del teléfono puede no marcar bien
/// todas las diferencias entre sonidos parecidos: úsalo como práctica de
/// oído, no como evaluación de tu acento.
class PronunciationScreen extends StatelessWidget {
  const PronunciationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Sonidos parecidos', 'Escucha y elige la palabra correcta', CupertinoIcons.waveform, const _PairsQuiz()),
      ('Acento de la palabra', 'Elige la sílaba que suena más fuerte', CupertinoIcons.textformat, const _StressQuiz()),
      ('Ritmo y entonación', 'Escucha el modelo y repítelo en voz alta', CupertinoIcons.music_note, const _RhythmList()),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Pronunciación')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Solo audio modelo: la app no graba ni puntúa tu voz.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => it.$4)),
                child: Row(children: [
                  Icon(it.$3, color: AppColors.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.$1, style: Theme.of(context).textTheme.titleMedium),
                        Text(it.$2, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class _PairsQuiz extends StatefulWidget {
  const _PairsQuiz();
  @override
  State<_PairsQuiz> createState() => _PairsQuizState();
}

class _PairsQuizState extends State<_PairsQuiz> {
  int _i = 0;
  late bool _playsA;
  String? _picked;
  int _ok = 0;
  bool _end = false;

  @override
  void initState() {
    super.initState();
    _playsA = _i.isEven;
  }

  MinimalPair get _p => PronunciationData.pairs[_i];
  String get _target => _playsA ? _p.a : _p.b;

  @override
  void dispose() {
    SpeechService.instance.stop();
    super.dispose();
  }

  void _choose(String w) {
    if (_picked != null) return;
    final ok = w == _target;
    setState(() {
      _picked = w;
      if (ok) _ok++;
    });
    PracticeLog.instance.recordEvent('pronunciation', ok, ref: '${_p.a}/${_p.b}');
  }

  void _next() {
    if (_i + 1 >= PronunciationData.pairs.length) {
      setState(() => _end = true);
      return;
    }
    setState(() {
      _i++;
      _playsA = (_i * 7 + 1).isEven; // alternancia fija, sin azar
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_end) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sonidos parecidos')),
        body: Center(child: Text('$_ok de ${PronunciationData.pairs.length} correctas')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Sonidos parecidos')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('${_i + 1} de ${PronunciationData.pairs.length}', style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => SpeechService.instance.speak(_target, slow: true),
            icon: const Icon(CupertinoIcons.speaker_2_fill, size: 18),
            label: const Text('Escuchar'),
          ),
          const SizedBox(height: 16),
          for (final w in [_p.a, _p.b])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => _choose(w),
                color: _picked == null
                    ? null
                    : (w == _target
                        ? AppColors.success.withOpacity(0.15)
                        : (w == _picked ? AppColors.error.withOpacity(0.15) : null)),
                child: Text(w, style: theme.textTheme.titleMedium),
              ),
            ),
          if (_picked != null) ...[
            const SizedBox(height: 8),
            Text(_p.tip, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Row(children: [
              OutlinedButton(
                onPressed: () => SpeechService.instance.speak(_p.a, slow: true),
                child: Text(_p.a),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => SpeechService.instance.speak(_p.b, slow: true),
                child: Text(_p.b),
              ),
              const Spacer(),
              FilledButton(onPressed: _next, child: const Text('Siguiente')),
            ]),
          ],
        ],
      ),
    );
  }
}

class _StressQuiz extends StatefulWidget {
  const _StressQuiz();
  @override
  State<_StressQuiz> createState() => _StressQuizState();
}

class _StressQuizState extends State<_StressQuiz> {
  int _i = 0;
  int? _picked;
  int _ok = 0;
  bool _end = false;

  StressWord get _w => PronunciationData.stress[_i];

  @override
  void dispose() {
    SpeechService.instance.stop();
    super.dispose();
  }

  void _choose(int k) {
    if (_picked != null) return;
    final ok = k == _w.stressed;
    setState(() {
      _picked = k;
      if (ok) _ok++;
    });
    PracticeLog.instance.recordEvent('pronunciation', ok, ref: 'stress:${_w.word}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_end) {
      return Scaffold(
        appBar: AppBar(title: const Text('Acento de la palabra')),
        body: Center(child: Text('$_ok de ${PronunciationData.stress.length} correctas')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Acento de la palabra')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('${_i + 1} de ${PronunciationData.stress.length}', style: theme.textTheme.bodySmall),
          const SizedBox(height: 10),
          Text(_w.word, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => SpeechService.instance.speak(_w.word, slow: true),
            icon: const Icon(CupertinoIcons.speaker_2_fill, size: 18),
            label: const Text('Escuchar'),
          ),
          const SizedBox(height: 14),
          Text('¿Qué sílaba suena más fuerte?', style: theme.textTheme.bodyLarge),
          const SizedBox(height: 10),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (var k = 0; k < _w.syllables.length; k++)
              ChoiceChip(
                label: Text(_w.syllables[k]),
                selected: _picked == k,
                selectedColor: k == _w.stressed
                    ? AppColors.success.withOpacity(0.3)
                    : AppColors.error.withOpacity(0.3),
                onSelected: (_) => _choose(k),
              ),
          ]),
          if (_picked != null) ...[
            const SizedBox(height: 12),
            Text('Correcto: ${_w.syllables[_w.stressed].toUpperCase()} '
                '(${_w.syllables.map((s) => s == _w.syllables[_w.stressed] ? s.toUpperCase() : s).join(' · ')})'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                if (_i + 1 >= PronunciationData.stress.length) {
                  setState(() => _end = true);
                } else {
                  setState(() {
                    _i++;
                    _picked = null;
                  });
                }
              },
              child: const Text('Siguiente'),
            ),
          ],
        ],
      ),
    );
  }
}

class _RhythmList extends StatelessWidget {
  const _RhythmList();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ritmo y entonación')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Escucha la frase y repítela en voz alta, imitando el ritmo.',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          for (final r in PronunciationData.rhythm)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.text, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(r.tip, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                    Row(children: [
                      OutlinedButton(
                        onPressed: () => SpeechService.instance.speak(r.text),
                        child: const Text('Normal'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () => SpeechService.instance.speak(r.text, slow: true),
                        child: const Text('Lento'),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
