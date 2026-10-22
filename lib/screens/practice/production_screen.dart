import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../data/production_prompts.dart';
import '../../services/feedback_service.dart';
import '../../services/practice_log.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';

/// Revisión básica de una respuesta abierta (lógica pura, con tests).
/// Criterios: longitud mínima y que aparezca al menos una palabra de cada
/// grupo de palabras clave. NO evalúa gramática ni estilo.
class OpenCheck {
  final bool longEnough;
  final int words;
  final List<bool> keywordGroupsOk;
  const OpenCheck(this.longEnough, this.words, this.keywordGroupsOk);
  bool get allOk => longEnough && keywordGroupsOk.every((e) => e);

  static OpenCheck run(ProductionPrompt p, String text) {
    final lower = text.toLowerCase();
    final words =
        text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;
    final groups = [
      for (final g in p.keywords) g.any((k) => lower.contains(k.toLowerCase()))
    ];
    return OpenCheck(words >= p.minWords, words, groups);
  }
}

class ProductionScreen extends StatelessWidget {
  const ProductionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Escribe en inglés')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Primero intenta responder tú; el modelo aparece después. '
            'Las respuestas abiertas se revisan con criterios básicos '
            '(longitud y palabras clave), no con una corrección gramatical completa.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          for (final level in ['A1', 'A2', 'B1']) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('Nivel $level (orientativo)', style: theme.textTheme.titleMedium),
            ),
            for (final p in ProductionPrompts.all.where((e) => e.level == level))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ProductionTaskScreen(prompt: p))),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                        p.kind == 'open' ? 'Escribir: ${p.prompt}' : p.prompt,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    const Icon(CupertinoIcons.chevron_right, size: 16),
                  ]),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class ProductionTaskScreen extends StatefulWidget {
  final ProductionPrompt prompt;
  const ProductionTaskScreen({super.key, required this.prompt});

  @override
  State<ProductionTaskScreen> createState() => _ProductionTaskScreenState();
}

class _ProductionTaskScreenState extends State<ProductionTaskScreen> {
  final _text = TextEditingController();
  int _attempts = 0;
  bool _done = false;
  bool _showModel = false;
  FeedbackResult? _fb;
  OpenCheck? _open;

  ProductionPrompt get p => widget.prompt;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String get _skill => p.kind == 'complete' ? 'grammar' : 'writing';

  Future<void> _submit() async {
    if (_text.text.trim().isEmpty) return;
    _attempts++;
    if (p.kind == 'open') {
      final r = OpenCheck.run(p, _text.text);
      setState(() {
        _open = r;
        if (r.allOk) _done = true;
      });
      if (_attempts == 1) {
        await PracticeLog.instance.recordEvent('writing', r.allOk, ref: 'pr:${p.id}');
      }
      return;
    }
    final fb = FeedbackService.check(_text.text, p.answers);
    setState(() {
      _fb = fb;
      if (fb.correct || _attempts >= 2) _done = true;
    });
    final ref = 'pr:${p.id}';
    if (_attempts == 1) {
      await PracticeLog.instance.recordEvent(_skill, fb.correct, ref: ref);
      if (fb.correct) {
        await PracticeLog.instance.clearError(ref);
      } else {
        await PracticeLog.instance.recordError(ref, fb.type ?? ErrorType.unclassified);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOpen = p.kind == 'open';
    return Scaffold(
      appBar: AppBar(title: Text('Nivel ${p.level}')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(p.prompt, style: theme.textTheme.titleLarge),
          if (p.sentence != null) ...[
            const SizedBox(height: 10),
            Text(p.sentence!, style: theme.textTheme.titleMedium),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            enabled: !_done,
            minLines: isOpen ? 4 : 1,
            maxLines: isOpen ? 8 : 2,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(hintText: 'Escribe en inglés'),
          ),
          const SizedBox(height: 12),
          if (!_done)
            Row(children: [
              FilledButton(
                onPressed: _submit,
                child: Text(_attempts == 0 ? 'Comprobar' : 'Intentar de nuevo'),
              ),
              const SizedBox(width: 10),
              if (_attempts > 0)
                TextButton(
                  onPressed: () => setState(() {
                    _done = true;
                    _showModel = true;
                  }),
                  child: const Text('Ver modelo'),
                ),
            ]),
          if (_fb != null) ...[
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(
                _fb!.correct ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.xmark_circle_fill,
                color: _fb!.correct ? AppColors.success : AppColors.error,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(_fb!.message, style: theme.textTheme.bodyMedium)),
            ]),
            if (_fb!.type != null)
              Text('Tipo de error: ${_fb!.type!.label}', style: theme.textTheme.bodySmall),
          ],
          if (_open != null) ..._openChecklist(theme),
          if (_done || _showModel) ...[
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Modelo', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(p.model, style: theme.textTheme.bodyLarge),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Listo')),
          ],
        ],
      ),
    );
  }

  List<Widget> _openChecklist(ThemeData theme) {
    final r = _open!;
    Widget row(bool ok, String t) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(children: [
            Icon(ok ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
                size: 18, color: ok ? AppColors.success : AppColors.warning),
            const SizedBox(width: 8),
            Expanded(child: Text(t, style: theme.textTheme.bodyMedium)),
          ]),
        );
    return [
      const SizedBox(height: 12),
      row(r.longEnough, 'Longitud: ${r.words} palabras (mínimo ${p.minWords}).'),
      for (var i = 0; i < r.keywordGroupsOk.length; i++)
        row(r.keywordGroupsOk[i],
            'Incluye una de: ${p.keywords[i].take(4).join(', ')}.'),
      const SizedBox(height: 8),
      Text(
        'Revisión básica: no corrige la gramática. Compara después con el modelo.',
        style: theme.textTheme.bodySmall,
      ),
    ];
  }
}
