import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../services/speech_service.dart';
import '../theme/app_colors.dart';

/// Botón de altavoz: lee `text` en inglés con la voz del sistema.
class SpeakButton extends StatelessWidget {
  final String text;
  final bool slow;
  final double size;
  final Color? color;
  const SpeakButton({
    super.key,
    required this.text,
    this.slow = false,
    this.size = 24,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: slow ? 'Escuchar despacio' : 'Escuchar',
      visualDensity: VisualDensity.compact,
      icon: Icon(
        slow ? CupertinoIcons.tortoise_fill : CupertinoIcons.speaker_2_fill,
        size: size,
        color: color ?? AppColors.primary,
      ),
      onPressed: () => SpeechService.instance.speak(text, slow: slow),
    );
  }
}
