import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/primary_button.dart';

/// Pantalla de perfil: permite ver y editar nombre, edad y nivel. Estos
/// datos son la fuente central de personalización de las clases (ver
/// services/personalization_service.dart) — al guardar aquí, todas las
/// pantallas que los usan se actualizan automáticamente porque leen de
/// `AppState.profile`, no de una copia propia.
///
/// La edad no se muestra en ningún lugar visible para otros usuarios
/// (no hay perfiles públicos ni backend todavía), solo aquí y en los
/// ejemplos de las clases del propio alumno.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _newCardsController;
  late TextEditingController _reviewLimitController;
  StartingLevel? _level;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppState>().profile;
    _nameController = TextEditingController(text: profile.name);
    _ageController = TextEditingController(text: profile.age?.toString() ?? '');
    _newCardsController = TextEditingController(text: '${profile.newCardsDailyLimit}');
    _reviewLimitController = TextEditingController(text: '${profile.reviewDailyLimit}');
    _level = profile.level;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _newCardsController.dispose();
    _reviewLimitController.dispose();
    super.dispose();
  }

  int? get _parsedAge => int.tryParse(_ageController.text.trim());
  int? get _parsedNewCards => int.tryParse(_newCardsController.text.trim());
  int? get _parsedReviewLimit => int.tryParse(_reviewLimitController.text.trim());

  bool get _canSave {
    final age = _parsedAge;
    final newCards = _parsedNewCards;
    final reviewLimit = _parsedReviewLimit;
    return _nameController.text.trim().isNotEmpty &&
        age != null &&
        age > 0 &&
        age < 120 &&
        newCards != null &&
        newCards >= 0 &&
        reviewLimit != null &&
        reviewLimit >= 0;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    await context.read<AppState>().updateProfile(
          name: _nameController.text.trim(),
          age: _parsedAge,
          level: _level,
          newCardsDailyLimit: _parsedNewCards,
          reviewDailyLimit: _parsedReviewLimit,
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perfil actualizado')),
    );
    setState(() => _dirty = false);
  }

  Future<void> _restoreDialog(BuildContext context) async {
    final controller = TextEditingController();
    final appState = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restaurar respaldo'),
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Pega aquí el respaldo'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text == null || text.trim().isEmpty) return;
    final ok = await appState.importBackup(text);
    messenger.showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Progreso restaurado'
            : 'Ese texto no es un respaldo válido; no se cambió nada.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tu perfil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text(
              'Estos datos personalizan los ejemplos de tus clases '
              '(como "My name is ___" o "I\'m ___ years old"). '
              'No se muestran a otros usuarios.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            Text('Nombre', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Tu nombre'),
              onChanged: (_) => setState(() => _dirty = true),
            ),
            const SizedBox(height: 20),
            Text('Edad', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _ageController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Tu edad en años'),
              onChanged: (_) => setState(() => _dirty = true),
            ),
            const SizedBox(height: 20),
            Text('Nivel inicial', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            ...StartingLevel.values.map(
              (level) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LevelTile(
                  label: level.label,
                  selected: _level == level,
                  onTap: () => setState(() {
                    _level = level;
                    _dirty = true;
                  }),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('Repaso diario', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(
              'Administra la carga de trabajo de tus sesiones de repaso, '
              'igual que los límites de tarjetas nuevas/repasos de Anki.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tarjetas nuevas/sesión', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _newCardsController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() => _dirty = true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Repasos/sesión', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _reviewLimitController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() => _dirty = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Tamaño de letra', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final option in const [('Normal', 1.0), ('Grande', 1.15), ('Muy grande', 1.3)])
                  ChoiceChip(
                    label: Text(option.$1),
                    selected: (context.watch<AppState>().profile.textScale - option.$2).abs() < 0.01,
                    onSelected: (_) =>
                        context.read<AppState>().updateProfile(textScale: option.$2),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Tema', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final option in const [('Automático', 'system'), ('Claro', 'light'), ('Oscuro', 'dark')])
                  ChoiceChip(
                    label: Text(option.$1),
                    selected: context.watch<AppState>().profile.themeMode == option.$2,
                    onSelected: (_) =>
                        context.read<AppState>().updateProfile(themeMode: option.$2),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Recordatorio diario', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            const _ReminderTile(),
            const SizedBox(height: 24),
            Text('Respaldo del progreso', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(
              'Tu progreso vive solo en este teléfono. Copia el respaldo y guárdalo '
              '(por ejemplo, en tus notas) para recuperarlo si cambias de teléfono.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () async {
                    final text = await context.read<AppState>().exportBackup();
                    await Clipboard.setData(ClipboardData(text: text));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Respaldo copiado')),
                    );
                  },
                  child: const Text('Copiar respaldo'),
                ),
                TextButton(
                  onPressed: () => _restoreDialog(context),
                  child: const Text('Restaurar'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Guardar',
              onPressed: (_canSave && _dirty) ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _LevelTile({required this.label, required this.selected, required this.onTap});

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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : theme.cardTheme.color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.primary : theme.dividerTheme.color ?? Colors.transparent,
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
              if (selected) const Icon(CupertinoIcons.checkmark_circle_fill, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final g = app.game;
    final time = TimeOfDay(hour: g.reminderHour, minute: g.reminderMinute);
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Avisarme para estudiar'),
          subtitle: Text('Todos los días a las ${time.format(context)}'),
          value: g.reminderEnabled,
          onChanged: (v) async {
            final ok = await app.setReminder(
                enabled: v, hour: g.reminderHour, minute: g.reminderMinute);
            if (!ok && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('No se pudo activar: revisa el permiso de notificaciones.'),
              ));
            }
          },
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(CupertinoIcons.clock),
            label: const Text('Cambiar hora'),
            onPressed: () async {
              final picked = await showTimePicker(context: context, initialTime: time);
              if (picked != null) {
                await app.setReminder(
                    enabled: g.reminderEnabled, hour: picked.hour, minute: picked.minute);
              }
            },
          ),
        ),
      ],
    );
  }
}
