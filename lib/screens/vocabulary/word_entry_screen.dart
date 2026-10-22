import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/dictionary_entries.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/speak_button.dart';
import '../../theme/app_icons.dart';
import '../../data/word_emoji.dart';
import '../../widgets/motion.dart';
import '../shell/main_shell.dart';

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

  final GlobalKey _practiceKey = GlobalKey();

  // ------------------------------ Piezas visuales ------------------------------

  /// Resalta en [text] la palabra que se estudia (y sus formas: pasado,
  /// participio, -s, -ed, -ing).
  Widget _highlighted(String text, Color c, TextStyle? base) {
    final forms = <String>{
      ...e.en.split(' / '),
      if (e.isVerb) ...e.past.split(' / '),
      if (e.isVerb) ...e.pp.split(' / '),
    }.where((f) => f.trim().isNotEmpty).map(RegExp.escape).toList();
    if (forms.isEmpty) return Text(text, style: base);
    final re = RegExp('\\b(?:${forms.join('|')})(?:s|es|ed|d|ing)?\\b', caseSensitive: false);
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(TextSpan(
        text: m.group(0),
        style: TextStyle(color: c, fontWeight: FontWeight.w800),
      ));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return RichText(text: TextSpan(style: base, children: spans));
  }

  /// Tarjeta de sección: fondo de la app, insignia de color con icono y
  /// entrada escalonada.
  Widget _section(ThemeData theme, int order, String title, Color c, Widget child,
      {required String emoji, Key? key}) {
    final dark = theme.brightness == Brightness.dark;
    return FadeSlideIn(
      key: key,
      delay: Duration(milliseconds: 70 * order),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: c.withOpacity(dark ? 0.35 : 0.22)),
          boxShadow: [
            BoxShadow(
              color: c.withOpacity(dark ? 0.10 : 0.10),
              blurRadius: 18,
              offset: const Offset(0, 8),
              spreadRadius: -6,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: c.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(AppIcons.spec(emoji).$1, size: 18, color: c),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title,
                    style: theme.textTheme.bodySmall?.copyWith(
                        letterSpacing: 1.1, fontWeight: FontWeight.w800, color: c)),
              ),
            ]),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }

  /// Fila de línea de tiempo: punto de color + línea + frase.
  Widget _timelineRow(ThemeData theme, String tag, Color c, String en, String es,
      {required bool last}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: c.withOpacity(0.4), blurRadius: 6)],
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 2, color: c.withOpacity(0.25)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 16, left: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                          decoration: BoxDecoration(
                            color: c.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(tag,
                              style: TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w800, color: c)),
                        ),
                        const SizedBox(height: 6),
                        _highlighted(
                          en,
                          c,
                          theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(es, style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  SpeakButton(text: en, size: 20, color: c),
                  SpeakButton(text: en, slow: true, size: 20, color: c),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(ThemeData theme) {
    final emoji = WordEmoji.of('w_${e.en.toLowerCase()}');
    return FadeSlideIn(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_accent, Color.lerp(_accent, const Color(0xFF8E54D6), 0.55)!],
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: _accent.withOpacity(0.35),
              blurRadius: 28,
              offset: const Offset(0, 14),
              spreadRadius: -6,
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(_kindLabel(e.kind),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2)),
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(e.en,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            height: 1.05)),
                  ),
                  const SizedBox(height: 4),
                  Text(e.es,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              children: [
                if (emoji != null)
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 32)),
                  ),
                if (emoji != null) const SizedBox(height: 6),
                Row(children: [
                  SpeakButton(text: e.en, size: 26, color: Colors.white),
                  SpeakButton(text: e.en, slow: true, size: 26, color: Colors.white),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _verbForms(ThemeData theme) {
    const c = Color(0xFF8E54D6);
    final forms = [('Presente', e.en), ('Pasado', e.past), ('Participio', e.pp)];
    return Row(
      children: [
        for (var i = 0; i < forms.length; i++) ...[
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              decoration: BoxDecoration(
                color: c.withOpacity(0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(forms[i].$1,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: c, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(forms[i].$2,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  SpeakButton(text: forms[i].$2.split(' / ').first, size: 18, color: c),
                ],
              ),
            ),
          ),
          if (i < forms.length - 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(CupertinoIcons.chevron_right, size: 14, color: c.withOpacity(0.6)),
            ),
        ],
      ],
    );
  }

  Widget _nativeBubble(ThemeData theme) {
    final c = AppColors.warning;
    final dark = theme.brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: c.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(CupertinoIcons.chat_bubble_2_fill, size: 18, color: c),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.withOpacity(dark ? 0.16 : 0.12),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
            ),
            child: Text(e.native, style: theme.textTheme.bodyLarge?.copyWith(height: 1.5)),
          ),
        ),
      ],
    );
  }

  Widget _practice(ThemeData theme, bool allAnswered, bool done, int correct) {
    const c = Color(0xFF1B8A5A);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < _qs.length; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 6,
                  margin: EdgeInsets.only(right: i < _qs.length - 1 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: _picked[i] == null
                        ? c.withOpacity(0.18)
                        : (_picked[i] == _qs[i].answer ? c : AppColors.error),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _qs.length; i++) ...[
          Row(
            children: [
              Expanded(
                child: Text('«${_qs[i].prompt}»',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              SpeakButton(text: _qs[i].prompt, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          for (var o = 0; o < _qs[i].options.length; o++) _option(theme, i, o),
          const SizedBox(height: 12),
        ],
        if (allAnswered || done)
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(children: [
                const Icon(CupertinoIcons.checkmark_seal_fill, color: c),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    allAnswered
                        ? '¡Mini-clase completada! $correct de ${_qs.length} correctas. +8 XP la primera vez.'
                        : 'Ya completaste esta mini-clase.',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _option(ThemeData theme, int i, int o) {
    final picked = _picked[i];
    final isAnswer = o == _qs[i].answer;
    final wrongPick = picked == o && !isAnswer;
    final Color? tint = picked == null
        ? null
        : (isAnswer ? AppColors.success : (wrongPick ? AppColors.error : null));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Pressable(
        onTap: picked != null
            ? null
            : () async {
                HapticFeedback.selectionClick();
                setState(() => _picked[i] = o);
                if (_picked.length == _qs.length && !_rewarded) {
                  _rewarded = true;
                  await context.read<AppState>().completeDictEntry(e.id);
                }
              },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: tint?.withOpacity(0.14) ?? theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tint ?? Colors.transparent, width: 1.4),
          ),
          child: Row(children: [
            Expanded(child: Text(_qs[i].options[o], style: theme.textTheme.bodyLarge)),
            if (picked != null && (isAnswer || wrongPick))
              Icon(
                isAnswer ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.xmark_circle_fill,
                color: tint,
                size: 20,
              ),
          ]),
        ),
      ),
    );
  }

  void _bottomAction(bool finished) {
    if (!finished) {
      final ctx = _practiceKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
      }
      return;
    }
    final shell = MainShellNavigator.of(context);
    Navigator.of(context).popUntil((r) => r.isFirst);
    shell?.goTo(3);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final fav = app.isFavorite(e.id);
    final done = app.isDictDone(e.id);
    final allAnswered = _picked.length == _qs.length;
    final correct = _picked.entries.where((m) => _qs[m.key].answer == m.value).length;
    const timeColors = [Color(0xFF3B74D1), Color(0xFFD98A1F), Color(0xFF1B8A5A)];
    var order = 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Palabra'),
        actions: [
          IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(
                fav ? CupertinoIcons.star_fill : CupertinoIcons.star,
                key: ValueKey(fav),
                color: fav ? AppColors.warning : null,
              ),
            ),
            onPressed: () => app.toggleFavorite(e.id),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _bottomAction(allAnswered || done),
              icon: Icon(
                  allAnswered || done ? CupertinoIcons.arrow_clockwise : CupertinoIcons.pencil_circle_fill,
                  size: 18),
              label: Text(allAnswered || done ? 'Ir a Repaso' : 'Hacer la mini-práctica'),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _header(theme),
          const SizedBox(height: 16),
          if (e.isVerb)
            _section(theme, order++, 'FORMAS DEL VERBO', const Color(0xFF8E54D6),
                _verbForms(theme),
                emoji: '🔁'),
          _section(
            theme,
            order++,
            'PRESENTE · PASADO · FUTURO',
            timeColors[0],
            Column(children: [
              _timelineRow(theme, 'Presente', timeColors[0], e.present.$1, e.present.$2,
                  last: false),
              _timelineRow(theme, 'Pasado', timeColors[1], e.pastEx.$1, e.pastEx.$2,
                  last: false),
              _timelineRow(theme, 'Futuro', timeColors[2], e.future.$1, e.future.$2,
                  last: true),
            ]),
            emoji: '⏱️',
          ),
          _section(
            theme,
            order++,
            'EN CADA CONTEXTO',
            const Color(0xFF1F9FA6),
            Column(children: [
              for (var i = 0; i < e.contexts.length; i++)
                _timelineRow(theme, e.contexts[i].$1, const Color(0xFF1F9FA6),
                    e.contexts[i].$2, e.contexts[i].$3,
                    last: i == e.contexts.length - 1),
            ]),
            emoji: '💬',
          ),
          _section(
            theme,
            order++,
            'MINI-CLASE',
            AppColors.primary,
            Text(e.tip, style: theme.textTheme.bodyLarge?.copyWith(height: 1.55)),
            emoji: '🎓',
          ),
          _section(theme, order++, 'LO QUE HACEN LOS NATIVOS', AppColors.warning,
              _nativeBubble(theme),
              emoji: '🗣️'),
          _section(
            theme,
            order++,
            'PRACTICA (3 PREGUNTAS)',
            const Color(0xFF1B8A5A),
            _practice(theme, allAnswered, done, correct),
            emoji: '🎯',
            key: _practiceKey,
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
