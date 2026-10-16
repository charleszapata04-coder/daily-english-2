import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../models/vocabulary_word.dart';
import '../../services/speech_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/confetti_burst.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/speak_button.dart';

/// Práctica de escucha: se oye una palabra y el alumno elige su
/// significado ("escucha y elige") o la escribe ("escucha y escribe").
class ListeningScreen extends StatefulWidget {
  const ListeningScreen({super.key});

  @override
  State<ListeningScreen> createState() => _ListeningScreenState();
}

class _Q {
  final VocabularyWord word;
  final bool typing;
  final List<VocabularyWord> options;
  _Q(this.word, this.typing, this.options);
}

class _ListeningScreenState extends State<ListeningScreen> {
  static const int _total = 10;
  List<_Q> _qs = [];
  int _i = 0;
  int _correct = 0;
  bool _answered = false;
  bool _lastOk = false;
  int? _picked;
  bool _xpGiven = false;
  final _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _build());
  }

  @override
  void dispose() {
    _text.dispose();
    SpeechService.instance.stop();
    super.dispose();
  }

  void _build() {
    final app = context.read<AppState>();
    final unlocked = app.unlockedWordIds;
    final pool = DemoContent.words.where((w) => unlocked.contains(w.id)).toList()
      ..shuffle(Random());
    if (pool.length < 4) {
      setState(() => _qs = []);
      return;
    }
    final picks = pool.take(_total).toList();
    final qs = <_Q>[];
    for (var k = 0; k < picks.length; k++) {
      final others = pool.where((w) => w.id != picks[k].id).toList()..shuffle(Random());
      final opts = [picks[k], ...others.take(3)]..shuffle(Random());
      qs.add(_Q(picks[k], k.isOdd, opts));
    }
    setState(() {
      _qs = qs;
      _i = 0;
      _correct = 0;
      _answered = false;
      _xpGiven = false;
    });
    _speakCurrent();
  }

  void _speakCurrent() {
    if (_qs.isEmpty || _i >= _qs.length) return;
    SpeechService.instance.speak(_qs[_i].word.english);
  }

  String _norm(String s) =>
      s.toLowerCase().replaceAll(RegExp(r"[^a-z' ]"), '').replaceAll(RegExp(r'\s+'), ' ').trim();

  void _answer(bool ok, {int? picked}) {
    if (_answered) return;
    setState(() {
      _answered = true;
      _lastOk = ok;
      _picked = picked;
      if (ok) _correct++;
    });
  }

  void _next() {
    setState(() {
      _i++;
      _answered = false;
      _picked = null;
      _text.clear();
    });
    if (_i < _qs.length) {
      _speakCurrent();
    } else if (!_xpGiven) {
      _xpGiven = true;
      context.read<AppState>().awardXp(_correct * 4);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Práctica de escucha')),
      body: SafeArea(
        child: _qs.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(28),
                child: Center(
                  child: Text(
                    'Desbloquea al menos 4 palabras (completa tu primera clase) para practicar la escucha.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : _i >= _qs.length
                ? _results(theme)
                : _question(theme),
      ),
    );
  }

  Widget _question(ThemeData theme) {
    final q = _qs[_i];
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ListView(
        children: [
          LinearProgressIndicator(
            value: _i / _qs.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(6),
            color: AppColors.primary,
          ),
          const SizedBox(height: 24),
          Text(
            q.typing ? 'Escucha y escribe lo que oyes' : 'Escucha y elige el significado',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: _speakCurrent,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary,
                  ),
                  child: const Icon(CupertinoIcons.speaker_3_fill, color: Colors.white, size: 44),
                ),
              ),
              const SizedBox(width: 12),
              SpeakButton(text: q.word.english, slow: true, size: 28),
            ],
          ),
          const SizedBox(height: 24),
          if (!q.typing)
            for (var k = 0; k < q.options.length; k++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _OptionTile(
                  label: q.options[k].spanish,
                  state: !_answered
                      ? _OptState.idle
                      : q.options[k].id == q.word.id
                          ? _OptState.right
                          : (_picked == k ? _OptState.wrong : _OptState.idle),
                  onTap: _answered ? null : () => _answer(q.options[k].id == q.word.id, picked: k),
                ),
              )
          else ...[
            TextField(
              controller: _text,
              enabled: !_answered,
              autocorrect: false,
              textCapitalization: TextCapitalization.none,
              decoration: const InputDecoration(hintText: 'Escribe en inglés'),
              onChanged: (_) => setState(() {}),
              onSubmitted: (v) => _answer(_norm(v) == _norm(q.word.english)),
            ),
            const SizedBox(height: 14),
            if (!_answered)
              PrimaryButton(
                label: 'Comprobar',
                onPressed: _text.text.trim().isEmpty
                    ? null
                    : () => _answer(_norm(_text.text) == _norm(q.word.english)),
              ),
          ],
          if (_answered) ...[
            const SizedBox(height: 8),
            AppCard(
              color: _lastOk ? AppColors.primaryLight : const Color(0x1FD1453B),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_lastOk ? '¡Correcto!' : 'Era:',
                      style: theme.textTheme.titleMedium?.copyWith(
                          color: _lastOk ? AppColors.primaryDark : AppColors.error)),
                  const SizedBox(height: 4),
                  Text('${q.word.english} = ${q.word.spanish}', style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: _i == _qs.length - 1 ? 'Ver resultado' : 'Siguiente',
              onPressed: _next,
            ),
          ],
        ],
      ),
    );
  }

  Widget _results(ThemeData theme) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$_correct / ${_qs.length}', style: theme.textTheme.displaySmall),
              const SizedBox(height: 8),
              Text('+${_correct * 4} XP', style: theme.textTheme.titleLarge?.copyWith(color: AppColors.primary)),
              const SizedBox(height: 28),
              PrimaryButton(label: 'Otra ronda', onPressed: _build),
              const SizedBox(height: 10),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Volver')),
            ],
          ),
        ),
        if (_correct >= 8) const Positioned.fill(child: ConfettiBurst()),
      ],
    );
  }
}

enum _OptState { idle, right, wrong }

class _OptionTile extends StatelessWidget {
  final String label;
  final _OptState state;
  final VoidCallback? onTap;
  const _OptionTile({required this.label, required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color border = state == _OptState.right
        ? AppColors.success
        : state == _OptState.wrong
            ? AppColors.error
            : theme.dividerColor;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: state == _OptState.idle ? 1 : 2),
        ),
        child: Text(label, style: theme.textTheme.bodyLarge),
      ),
    );
  }
}
