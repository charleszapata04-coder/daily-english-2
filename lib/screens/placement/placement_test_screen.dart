import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/placement_test.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/primary_button.dart';

/// Test de nivel: 35 preguntas (5 por nivel A0-C2). Al terminar recomienda
/// un nivel y, si el alumno quiere, salta el curso hasta ahí (marca como
/// completadas las clases anteriores).
class PlacementTestScreen extends StatefulWidget {
  const PlacementTestScreen({super.key});

  @override
  State<PlacementTestScreen> createState() => _PlacementTestScreenState();
}

class _PlacementTestScreenState extends State<PlacementTestScreen> {
  final List<int?> _answers =
      List<int?>.filled(PlacementTest.questions.length, null);
  int _index = 0;
  int? _selected;
  bool _done = false;

  void _choose(int i) {
    if (_selected != null) return;
    setState(() {
      _selected = i;
      _answers[_index] = i;
    });
  }

  void _next() {
    if (_index < PlacementTest.questions.length - 1) {
      setState(() {
        _index++;
        _selected = null;
      });
    } else {
      setState(() => _done = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Test de nivel')),
      body: SafeArea(child: _done ? _result(context) : _question(context)),
    );
  }

  Widget _question(BuildContext context) {
    final theme = Theme.of(context);
    final q = PlacementTest.questions[_index];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text('Pregunta ${_index + 1} de ${PlacementTest.questions.length}',
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: _index / PlacementTest.questions.length,
          color: AppColors.primary,
        ),
        const SizedBox(height: 24),
        Text(q.prompt, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 16),
        for (var i = 0; i < q.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => _choose(i),
              child: Row(
                children: [
                  Expanded(child: Text(q.options[i], style: theme.textTheme.titleMedium)),
                  if (_selected == i)
                    const Icon(CupertinoIcons.checkmark_circle_fill,
                        color: AppColors.primary),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        // No se revela si la respuesta fue correcta: es un test, no una clase.
        PrimaryButton(
          label: _index == PlacementTest.questions.length - 1 ? 'Ver resultado' : 'Siguiente',
          onPressed: _selected == null ? null : _next,
        ),
      ],
    );
  }

  Widget _result(BuildContext context) {
    final theme = Theme.of(context);
    final level = PlacementTest.recommendedLevel(_answers);
    final lessonId = PlacementTest.startLesson[level]!;
    final correct = [
      for (var i = 0; i < _answers.length; i++)
        if (_answers[i] == PlacementTest.questions[i].correct) 1
    ].length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Acertaste $correct de ${PlacementTest.questions.length}',
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        Text('Te recomendamos empezar en $level',
            style: theme.textTheme.headlineMedium),
        const SizedBox(height: 12),
        for (final l in PlacementTest.levels)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '$l: ${[
                for (var i = 0; i < _answers.length; i++)
                  if (PlacementTest.questions[i].level == l &&
                      _answers[i] == PlacementTest.questions[i].correct)
                    1
              ].length} de 5',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        const SizedBox(height: 16),
        Text(
          lessonId == 'l_c1'
              ? 'Empieza desde la primera clase.'
              : 'Si aceptas, se marcarán como completadas las clases anteriores '
                  'y empezarás en la primera clase de $level. Podrás volver a '
                  'repasar las anteriores cuando quieras desde Curso.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: lessonId == 'l_c1' ? 'Empezar' : 'Empezar en $level',
          onPressed: () async {
            await context.read<AppState>().startFromLesson(lessonId);
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Mantener mi progreso actual'),
        ),
      ],
    );
  }
}
