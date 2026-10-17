import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/dictionary_entries.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/speak_button.dart';
import '../../theme/app_icons.dart';

/// Ficha de una palabra: formas, frases en presente/pasado/futuro, frases por
/// contexto, mini-clase (explicación + dato de nativos) y práctica rápida.
class WordEntryScreen extends StatefulWidget {
  final DictEntry entry;
  const WordEntryScreen({super.key, required this.entry});

  @override
  State<WordEntryScreen> createState() => _WordEntryScreenState();
}

class _WordEntryScreenState extends State<WordEntryScreen> {
  static const _accent = Color(0xFF3B74D1);
  late final List<_Q> _qs = _buildQuestions(widget.entry);
  final Map<int, int> _picked = {};
  bool _rewarded = false;

  DictEntry get e => widget.entry;

  static int _hash(String s) => s.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x7fffffff);

  static List<_Q> _buildQuestions(DictEntry e) {
    final phrases = <(String, String)>[e.present, e.pastEx, e.future, for (final c in e.contexts) (c.$2, c.$3)];
    final h = _hash(e.en);
    final idx = <int>{h % 6, (h + 2) % 6, (h + 4) % 6}.toList();
    final all = DictionaryData.entries;
    final qs = <_Q>[];
    for (var k = 0; k < idx.length; k++) {
      final p = phrases[idx[k]];
      final wrong = <String>[];
      var step = 1;
      while (wrong.length < 2) {
        final other = all[(h + k * 17 + step * 53) % all.length];
        step++;
        if (other.en == e.en) continue;
        final cand = other.present.$2;
        if (cand != p.$2 && !wrong.contains(cand)) wrong.add(cand);
      }
      final opts = [p.$2, ...wrong];
      final rot = (h + k) % 3;
      final rotated = [...opts.sublist(rot), ...opts.sublist(0, rot)];
      qs.add(_Q(p.$1, rotated, rotated.indexOf(p.$2)));
    }
    return qs;
  }

  Widget _card(ThemeData theme, String title, Color c, Widget child, {String? emoji}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.withOpacity(0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              if (emoji != null) ...[
                Icon(AppIcons.spec(emoji).$1, size: 18, color: c),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(title,
                    style: theme.textTheme.bodySmall?.copyWith(
                        letterSpacing: 1.2, fontWeight: FontWeight.w800, color: c)),
              ),
            ]),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _phrase(ThemeData theme, String tag, Color c, String en, String es) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                        color: c.withOpacity(0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text(tag,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c)),
                  ),
                  const SizedBox(height: 4),
                  Text(en,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  Text(es, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            SpeakButton(text: en, size: 20, color: c),
            SpeakButton(text: en, slow: true, size: 20, color: c),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final fav = app.isFavorite(e.id);
    final done = app.isDictDone(e.id);
    final allAnswered = _picked.length == _qs.length;
    final correct = _picked.entries.where((m) => _qs[m.key].answer == m.value).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Palabra'),
        actions: [
          IconButton(
            icon: Icon(fav ? CupertinoIcons.star_fill : CupertinoIcons.star,
                color: fav ? AppColors.warning : null),
            onPressed: () => app.toggleFavorite(e.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_accent, _accent.withOpacity(0.7)]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.en,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(e.es,
                          style: const TextStyle(color: Colors.white, fontSize: 18)),
                      const SizedBox(height: 8),
                      Text(_kindLabel(e.kind),
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12, letterSpacing: 1.2)),
                    ],
                  ),
                ),
                SpeakButton(text: e.en, size: 28, color: Colors.white),
                SpeakButton(text: e.en, slow: true, size: 28, color: Colors.white),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (e.isVerb)
            _card(
              theme,
              'FORMAS DEL VERBO',
              const Color(0xFF8E54D6),
              Row(
                children: [
                  for (final f in [
                    ('Presente', e.en),
                    ('Pasado', e.past),
                    ('Participio', e.pp),
                  ])
                    Expanded(
                      child: Column(
                        children: [
                          Text(f.$1, style: theme.textTheme.bodySmall),
                          const SizedBox(height: 4),
                          Text(f.$2,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800)),
                          SpeakButton(text: f.$2.split(' / ').first, size: 18),
                        ],
                      ),
                    ),
                ],
              ),
              emoji: '🔁',
            ),
          _card(
            theme,
            'PRESENTE · PASADO · FUTURO',
            _accent,
            Column(
              children: [
                _phrase(theme, 'Presente', _accent, e.present.$1, e.present.$2),
                _phrase(theme, 'Pasado', const Color(0xFFD98A1F), e.pastEx.$1, e.pastEx.$2),
                _phrase(theme, 'Futuro', const Color(0xFF1B8A5A), e.future.$1, e.future.$2),
              ],
            ),
            emoji: '⏱️',
          ),
          _card(
            theme,
            'EN CADA CONTEXTO',
            const Color(0xFF1F9FA6),
            Column(
              children: [
                for (final c in e.contexts)
                  _phrase(theme, c.$1, const Color(0xFF1F9FA6), c.$2, c.$3),
              ],
            ),
            emoji: '💬',
          ),
          _card(theme, 'MINI-CLASE', AppColors.primary,
              Text(e.tip, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
              emoji: '🎓'),
          _card(theme, 'LO QUE HACEN LOS NATIVOS', AppColors.warning,
              Text(e.native, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
              emoji: '🗣️'),
          _card(
            theme,
            'PRACTICA (3 PREGUNTAS)',
            const Color(0xFF1B8A5A),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < _qs.length; i++) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text('«${_qs[i].prompt}»',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      SpeakButton(text: _qs[i].prompt, size: 20),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (var o = 0; o < _qs[i].options.length; o++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            backgroundColor: _picked[i] == null
                                ? null
                                : (o == _qs[i].answer
                                    ? AppColors.success.withOpacity(0.15)
                                    : (_picked[i] == o
                                        ? AppColors.error.withOpacity(0.15)
                                        : null)),
                          ),
                          onPressed: _picked[i] != null
                              ? null
                              : () async {
                                  setState(() => _picked[i] = o);
                                  if (_picked.length == _qs.length && !_rewarded) {
                                    _rewarded = true;
                                    await context.read<AppState>().completeDictEntry(e.id);
                                  }
                                },
                          child: Text(_qs[i].options[o]),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                ],
                if (allAnswered || done)
                  Text(
                    allAnswered
                        ? '¡Mini-clase completada! $correct de ${_qs.length} correctas. +8 XP la primera vez.'
                        : '✅ Ya completaste esta mini-clase.',
                    style: theme.textTheme.titleSmall,
                  ),
              ],
            ),
            emoji: '🎯',
          ),
        ],
      ),
    );
  }

  static String _kindLabel(String k) => switch (k) {
        'v' => 'VERBO',
        'n' => 'SUSTANTIVO',
        'adj' => 'ADJETIVO',
        'adv' => 'ADVERBIO',
        _ => k.toUpperCase(),
      };
}

class _Q {
  final String prompt;
  final List<String> options;
  final int answer;
  _Q(this.prompt, this.options, this.answer);
}
