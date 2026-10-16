import 'package:flutter/material.dart';

/// Texto que resalta en NEGRITA y color las palabras que el alumno va a
/// aprender en la clase (todas las apariciones, sin distinguir mayúsculas).
class HighlightedText extends StatelessWidget {
  final String text;
  final List<String> words;
  final TextStyle? style;
  final Color color;
  final TextAlign textAlign;

  const HighlightedText(
    this.text, {
    super.key,
    required this.words,
    required this.color,
    this.style,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(TextSpan(children: spans(text, words, base, color)), textAlign: textAlign);
  }

  static List<InlineSpan> spans(String text, List<String> words, TextStyle base, Color color) {
    final ws = words.where((w) => w.trim().length > 1).map((w) => RegExp.escape(w.trim())).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    if (ws.isEmpty) return [TextSpan(text: text, style: base)];
    final re = RegExp('(?<![A-Za-zÁÉÍÓÚáéíóúñ])(${ws.join('|')})(?![A-Za-zÁÉÍÓÚáéíóúñ])',
        caseSensitive: false);
    final hi = base.copyWith(
      fontWeight: FontWeight.w800,
      color: color,
      backgroundColor: color.withOpacity(0.12),
    );
    final out = <InlineSpan>[];
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > last) out.add(TextSpan(text: text.substring(last, m.start), style: base));
      out.add(TextSpan(text: m.group(0), style: hi));
      last = m.end;
    }
    if (last < text.length) out.add(TextSpan(text: text.substring(last), style: base));
    return out;
  }
}
