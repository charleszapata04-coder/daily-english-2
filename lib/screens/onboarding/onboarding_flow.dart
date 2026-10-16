import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../shell/main_shell.dart';

/// Flujo de incorporación: nombre + edad -> nivel -> objetivo diario ->
/// listo. Las preferencias se guardan localmente (AppState.saveOnboarding)
/// y no hay autenticación real: es el modo local de demostración. Nombre
/// y edad son obligatorios porque alimentan la personalización de las
/// clases (ver services/personalization_service.dart).
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final PageController _pageController = PageController();
  int _step = 0;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  StartingLevel? _selectedLevel;
  String? _selectedGoalId;

  static const int totalSteps = 3;

  int? get _parsedAge => int.tryParse(_ageController.text.trim());

  bool get _canContinue {
    switch (_step) {
      case 0:
        final age = _parsedAge;
        return _nameController.text.trim().isNotEmpty &&
            age != null &&
            age > 0 &&
            age < 120;
      case 1:
        return _selectedLevel != null;
      case 2:
        return _selectedGoalId != null;
      default:
        return false;
    }
  }

  void _next() {
    if (_step < totalSteps - 1) {
      setState(() => _step++);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    } else {
      _finish();
    }
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step--);
    _pageController.previousPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  Future<void> _finish() async {
    final appState = context.read<AppState>();
    await appState.saveOnboarding(
      name: _nameController.text.trim(),
      age: _parsedAge!,
      level: _selectedLevel!,
      dailyGoalId: _selectedGoalId!,
    );
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: _back,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Row(
                children: List.generate(totalSteps, (i) {
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: i == totalSteps - 1 ? 0 : 8),
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= _step
                            ? AppColors.primary
                            : AppColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _NameAgeStep(
                    nameController: _nameController,
                    ageController: _ageController,
                    onChanged: () => setState(() {}),
                  ),
                  _LevelStep(
                    selected: _selectedLevel,
                    onSelect: (level) => setState(() => _selectedLevel = level),
                  ),
                  _GoalStep(
                    selected: _selectedGoalId,
                    onSelect: (id) => setState(() => _selectedGoalId = id),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
              child: PrimaryButton(
                label: _step == totalSteps - 1 ? 'Empezar a aprender' : 'Continuar',
                trailingIcon: CupertinoIcons.forward,
                onPressed: _canContinue ? _next : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nombre y edad son obligatorios: la app los usa como fuente central
/// de datos para personalizar ejemplos, ejercicios y diálogos en todas
/// las clases (ver `services/personalization_service.dart`). Si el
/// alumno no los completa, no puede continuar, pero una vez guardados
/// las clases nunca se bloquean si algún dato llegara a faltar más
/// adelante.
class _NameAgeStep extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController ageController;
  final VoidCallback onChanged;
  const _NameAgeStep({
    required this.nameController,
    required this.ageController,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('¿Cómo te llamas?', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            'Usaremos tu nombre y tu edad en los ejemplos de las clases, '
            'como "My name is ___" o "I\'m ___ years old".',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Text('Nombre', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          TextField(
            controller: nameController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Tu nombre'),
            onChanged: (_) => onChanged(),
          ),
          const SizedBox(height: 20),
          Text('Edad', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          TextField(
            controller: ageController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'Tu edad en años'),
            onChanged: (_) => onChanged(),
          ),
        ],
      ),
    );
  }
}

class _LevelStep extends StatelessWidget {
  final StartingLevel? selected;
  final ValueChanged<StartingLevel> onSelect;
  const _LevelStep({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('¿Cuál es tu nivel?', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            'Así adaptamos tu primera clase y tu vocabulario diario.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          ...StartingLevel.values.map(
            (level) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SelectableTile(
                label: level.label,
                selected: selected == level,
                onTap: () => onSelect(level),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalStep extends StatelessWidget {
  final String? selected;
  final ValueChanged<String> onSelect;
  const _GoalStep({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('¿Cuál es tu objetivo diario?', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            'Puedes cambiarlo cuando quieras desde tu perfil.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          ...DailyGoal.options.map(
            (goal) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SelectableTile(
                label: goal.label,
                selected: selected == goal.id,
                onTap: () => onSelect(goal.id),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectableTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SelectableTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : theme.cardTheme.color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : theme.dividerTheme.color ?? Colors.transparent,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: selected ? AppColors.primaryDark : null,
                  ),
                ),
              ),
              if (selected)
                const Icon(CupertinoIcons.checkmark_circle_fill, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
