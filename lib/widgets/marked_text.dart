import 'package:flutter/material.dart';

/// Texto con `*palabra*` en negrita (y color opcional). Los asteriscos no se
/// muestran. Se usa para resaltar la palabra que se está aprendiendo.
class MarkedText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Color? boldColor;
  final TextAlign textAlign;
  const MarkedText(
    this.text, {
    super.key,
    this.style,
    this.boldColor,
    this.textAlign = TextAlign.center,
  });

  /// Quita las marcas `*` (para comparar o mostrar texto plano).
  static String plain(String s) => s.replaceAll('*', '');

  static List<InlineSpan> spans(String text, TextStyle base, Color? boldColor) {
    final bold = base.copyWith(fontWeight: FontWeight.w800, color: boldColor ?? base.color);
    final parts = text.split('*');
    return [
      for (var i = 0; i < parts.length; i++)
        if (parts[i].isNotEmpty) TextSpan(text: parts[i], style: i.isOdd ? bold : base),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(TextSpan(children: spans(text, base, boldColor)), textAlign: textAlign);
  }
}
