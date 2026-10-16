import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import '../data/word_contexts.dart';
import '../data/word_emoji.dart';
import '../models/vocabulary_word.dart';
import '../theme/app_colors.dart';
import 'speak_button.dart';
import 'marked_text.dart';

/// Tarjeta de vocabulario con animación de volteo (frente: inglés,
/// reverso: significado + ejemplo). El audio solo se muestra si la
/// palabra tiene `audioAsset`; no se simula un reproductor funcional sin
/// archivo real.
class VocabularyFlipCard extends StatefulWidget {
  final VocabularyWord word;
  final VoidCallback? onPlayAudio;

  const VocabularyFlipCard({super.key, required this.word, this.onPlayAudio});

  @override
  State<VocabularyFlipCard> createState() => _VocabularyFlipCardState();
}

class _VocabularyFlipCardState extends State<VocabularyFlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  bool _showingBack = false;

  @override
  void didUpdateWidget(covariant VocabularyFlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.word.id != widget.word.id) {
      _showingBack = false;
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _flip() {
    if (_showingBack) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
    setState(() => _showingBack = !_showingBack);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: _flip,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final angle = _controller.value * 3.14159;
          final isBack = _controller.value > 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0015)
              ..rotateY(angle),
            child: isBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(3.14159),
                    child: _buildBack(theme),
                  )
                : _buildFront(theme),
          );
        },
      ),
    );
  }

  Widget _buildFront(ThemeData theme) {
    return Container(
      key: const ValueKey('front'),
      width: double.infinity,
      height: 280,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: theme.dividerTheme.color ?? Colors.transparent),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.word.english,
            style: theme.textTheme.displayLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            widget.word.phonetic,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SpeakButton(text: widget.word.english, size: 32),
              SpeakButton(text: widget.word.english, slow: true, size: 30),
            ],
          ),
          const Spacer(),
          Text(
            'Toca para ver el significado',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildBack(ThemeData theme) {
    return Container(
      key: const ValueKey('back'),
      width: double.infinity,
      height: 280,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.primary.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (WordEmoji.of(widget.word.id) != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(WordEmoji.of(widget.word.id)!,
                  style: const TextStyle(fontSize: 44)),
            ),
          Text(
            widget.word.spanish,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.primaryDark,
            ),
          ),
          if (WordContexts.pastForms[widget.word.id] != null) ...[
            const SizedBox(height: 4),
            Text(
              'pasado: ${WordContexts.pastForms[widget.word.id]}',
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.primaryDark),
            ),
          ],
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in WordContexts.forWord(widget.word)) ...[
                    MarkedText(
                      c.past ? '${c.en}  (pasado)' : c.en,
                      textAlign: TextAlign.start,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        color: AppColors.lightTextPrimary,
                      ),
                      boldColor: AppColors.primaryDark,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      MarkedText.plain(c.es),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
