import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/passages.dart';
import '../../services/practice_log.dart';
import '../../services/speech_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';

/// Lista de lecturas (listening == false) o de escuchas (listening == true).
/// Ambas usan los mismos textos: en "Escucha" el texto está oculto hasta
/// que el alumno responde las preguntas.
class PassagesScreen extends StatelessWidget {
  final bool listening;
  const PassagesScreen({super.key, required this.listening});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(listening ? 'Escucha de frases' : 'Lectura')),
      body: AnimatedBuilder(
        animation: PracticeLog.instance,
        builder: (context, _) {
          PracticeLog.instance.load();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                listening
                    ? 'Escucha primero, responde y después comprueba con la transcripción.'
                    : 'Lee el texto, responde las preguntas y repasa el vocabulario.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text('El nivel es orientativo (A1–B1).', style: theme.textTheme.bodySmall),
              const SizedBox(height: 14),
              for (final p in Passages.all)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _tile(context, p),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, Passage p) {
    final theme = Theme.of(context);
    final res = PracticeLog.instance.passageResult(p.id, listening ? 'listen' : 'read');
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PassageScreen(passage: p, listening: listening))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text('${Passages.kindLabel(p.kind)} · ${p.level}',
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (res != null)
            Text('${res.correct}/${res.total}',
                style: theme.textTheme.titleSmall?.copyWith(color: AppColors.success)),
          const Icon(CupertinoIcons.chevron_right, size: 16),
        ],
      ),
    );
  }
}

class PassageScreen extends StatefulWidget {
  final Passage passage;
  final bool listening;
  const PassageScreen({super.key, required this.passage, required this.listening});

  @override
  State<PassageScreen> createState() => _PassageScreenState();
}

class _PassageScreenState extends State<PassageScreen> {
  late final List<int?> _answers =
      List<int?>.filled(widget.passage.questions.length, null);
  bool _submitted = false;
  bool _showText = false;
  bool _showTranslation = false;
  bool _slow = false;

  Passage get p => widget.passage;
  bool get _textVisible => !widget.listening || _showText || _submitted;

  @override
  void initState() {
    super.initState();
    _showText = !widget.listening;
  }

  @override
  void dispose() {
    SpeechService.instance.stop();
    super.dispose();
  }

  Future<void> _play() async {
    final lines = p.text.split('\n');
    final segs = <(String, String)>[
      for (final l in lines) ('en', l.replaceFirst(RegExp(r'^[A-Za-z]+: '), '')),
    ];
    await SpeechService.instance.speakSegments(segs, slow: _slow);
  }

  Future<void> _submit() async {
    var correct = 0;
    for (var i = 0; i < p.questions.length; i++) {
      if (_answers[i] == p.questions[i].correct) correct++;
    }
    setState(() => _submitted = true);
    await PracticeLog.instance.recordPassage(
        p.id, widget.listening ? 'listen' : 'read', correct, p.questions.length);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allAnswered = !_answers.contains(null);
    return Scaffold(
      appBar: AppBar(title: Text(p.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('${Passages.kindLabel(p.kind)} · nivel ${p.level} (orientativo)',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          Wrap(spacing: 10, children: [
            FilledButton.icon(
              onPressed: _play,
              icon: const Icon(CupertinoIcons.play_fill, size: 16),
              label: const Text('Escuchar'),
            ),
            OutlinedButton(
              onPressed: () => SpeechService.instance.stop(),
              child: const Text('Pausar'),
            ),
            FilterChip(
              label: const Text('Voz lenta'),
              selected: _slow,
              onSelected: (v) => setState(() => _slow = v),
            ),
          ]),
          const SizedBox(height: 14),
          if (_textVisible)
            AppCard(child: Text(p.text, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)))
          else
            OutlinedButton(
              onPressed: () => setState(() => _showText = true),
              child: const Text('Mostrar transcripción'),
            ),
          const SizedBox(height: 8),
          if (_textVisible)
            TextButton(
              onPressed: () => setState(() => _showTranslation = !_showTranslation),
              child: Text(_showTranslation ? 'Ocultar traducción' : 'Ver traducción (opcional)'),
            ),
          if (_showTranslation && _textVisible)
            Text(p.translation, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 18),
          Text('Preguntas', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (var qi = 0; qi < p.questions.length; qi++) ..._question(theme, qi),
          if (!_submitted)
            FilledButton(
              onPressed: allAnswered ? _submit : null,
              child: const Text('Comprobar'),
            ),
          if (_submitted) ...[
            const SizedBox(height: 8),
            Text('Vocabulario', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            for (final v in p.vocab)
              Text('• ${v.$1} — ${v.$2}', style: theme.textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }

  List<Widget> _question(ThemeData theme, int qi) {
    final q = p.questions[qi];
    return [
      Text('${qi + 1}. ${q.question}', style: theme.textTheme.bodyLarge),
      const SizedBox(height: 6),
      for (var k = 0; k < q.options.length; k++)
        RadioListTile<int>(
          dense: true,
          contentPadding: EdgeInsets.zero,
          value: k,
          groupValue: _answers[qi],
          onChanged: _submitted ? null : (v) => setState(() => _answers[qi] = v),
          title: Text(
            q.options[k],
            style: _submitted && k == q.correct
                ? TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)
                : (_submitted && _answers[qi] == k && k != q.correct
                    ? TextStyle(color: AppColors.error)
                    : null),
          ),
        ),
      const SizedBox(height: 8),
    ];
  }
}
