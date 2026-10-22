import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';
import 'assessment_screen.dart';
import 'passages_screen.dart';
import 'production_screen.dart';
import 'pronunciation_screen.dart';

/// Entrada a las prácticas extra: lectura, escucha de frases, escribir,
/// pronunciación (solo audio) y "Mi dominio".
class PracticeHubScreen extends StatelessWidget {
  const PracticeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, IconData, Widget)>[
      ('Lectura', 'Textos cortos con preguntas', CupertinoIcons.book, const PassagesScreen(listening: false)),
      ('Escucha de frases', 'Oye, responde y luego lee', CupertinoIcons.headphones, const PassagesScreen(listening: true)),
      ('Escribe en inglés', 'Traduce, completa y redacta', CupertinoIcons.pencil, const ProductionScreen()),
      ('Pronunciación', 'Sonidos, acento y ritmo (audio)', CupertinoIcons.waveform, const PronunciationScreen()),
      ('Mi dominio', 'Pruebas, errores y recomendaciones', CupertinoIcons.chart_bar, const AssessmentScreen()),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Práctica extra')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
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
                  const Icon(CupertinoIcons.chevron_right, size: 16),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
