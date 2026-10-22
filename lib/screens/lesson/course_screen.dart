import 'package:flutter/material.dart';
import '../../widgets/motion.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../models/lesson.dart';
import '../../models/unit.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/lesson_style.dart';
import '../../widgets/app_card.dart';
import '../placement/placement_test_screen.dart';
import 'lesson_screen.dart';
import '../../theme/app_icons.dart';

/// Pestaña "Curso": camino de lecciones por nivel. Se elige el nivel arriba
/// (A0…C2) y se ve una línea de tiempo con nodos por clase (hecha, de hoy,
/// bloqueada). Solo se construye lo que se ve (ListView.builder).
class CourseScreen extends StatefulWidget {
  const CourseScreen({super.key});

  @override
  State<CourseScreen> createState() => _CourseScreenState();
}

class _CourseScreenState extends State<CourseScreen> {
  static const _levels = ['A0', 'A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  String? _level;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final today = appState.nextLesson;
    final level = _level ?? today.levelCode;
    final accent = LessonStyle.color(level);

    // Aplana las unidades del nivel elegido en una lista de filas.
    final rows = <Object>[];
    for (final unit in DemoContent.units.where((u) => u.levelCode == level)) {
      final lessons = DemoContent.lessonsForUnit(unit.id);
      if (lessons.isEmpty) continue;
      rows.add(unit);
      rows.addAll(lessons);
    }
    final total = DemoContent.allLessons.where((l) => l.levelCode == level).length;
    final done = DemoContent.allLessons
        .where((l) => l.levelCode == level && appState.progressFor(l.id).completed)
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Curso')),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        itemCount: rows.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) return _header(context, appState, level, accent, done, total);
          final row = rows[i - 1];
          if (row is CourseUnit) return _unitHeader(context, row, accent);
          final lesson = row as Lesson;
          final isLastInUnit = i >= rows.length || rows[i] is! Lesson;
          return _LessonNode(
            lesson: lesson,
            accent: accent,
            isToday: lesson.id == today.id,
            isLast: isLastInUnit,
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, AppState app, String level, Color accent, int done, int total) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [accent, accent.withOpacity(0.7)],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NIVEL $level',
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            letterSpacing: 1.3,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('$done de $total clases',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    AnimatedBar(
                      value: total == 0 ? 0 : done / total,
                      height: 8,
                      color: Colors.white,
                      background: Colors.white24,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${app.completedLessonsCount} de ${DemoContent.course.totalLessons} en total',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final lv in _levels)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(lv, style: const TextStyle(fontWeight: FontWeight.w800)),
                    selected: lv == level,
                    selectedColor: LessonStyle.color(lv).withOpacity(0.2),
                    onSelected: (_) => setState(() => _level = lv),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        AppCard(
          padding: const EdgeInsets.all(14),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const PlacementTestScreen(),
          )),
          child: Row(
            children: [
              const Icon(CupertinoIcons.checkmark_seal_fill, color: AppColors.primary, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Test de nivel', style: theme.textTheme.titleMedium),
                    Text('25 preguntas para saber por dónde empezar',
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(CupertinoIcons.chevron_right),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _unitHeader(BuildContext context, CourseUnit u, Color accent) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_unitIcon(u.id), size: 20, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(u.title, style: theme.textTheme.titleLarge)),
        ],
      ),
    );
  }
}

class _LessonNode extends StatelessWidget {
  final Lesson lesson;
  final Color accent;
  final bool isToday;
  final bool isLast;
  const _LessonNode({
    required this.lesson,
    required this.accent,
    required this.isToday,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final done = app.progressFor(lesson.id).completed;
    final unlocked = app.isLessonUnlocked(lesson.id);
    final Color nodeBg = done ? accent : (isToday ? accent.withOpacity(0.18) : theme.dividerColor.withOpacity(0.5));
    final Color nodeFg = done ? Colors.white : (isToday ? accent : theme.hintColor);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nodeBg,
                    border: isToday ? Border.all(color: accent, width: 2.5) : null,
                    boxShadow: isToday
                        ? [BoxShadow(color: accent.withOpacity(0.35), blurRadius: 12, spreadRadius: 2)]
                        : null,
                  ),
                  child: Icon(
                    !unlocked
                        ? CupertinoIcons.lock_fill
                        : done
                            ? CupertinoIcons.checkmark_alt
                            : CupertinoIcons.play_fill,
                    size: 17,
                    color: nodeFg,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      decoration: BoxDecoration(
                        color: done ? accent.withOpacity(0.6) : theme.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                padding: const EdgeInsets.all(14),
                color: isToday ? accent.withOpacity(0.10) : null,
                onTap: unlocked
                    ? () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
                        )
                    : null,
                child: Opacity(
                  opacity: unlocked ? 1 : 0.5,
                  child: Row(
                    children: [
                      IconBadge(LessonStyle.emoji(lesson.title, lesson.levelCode),
                          size: 44, color: LessonStyle.color(lesson.levelCode)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isToday)
                              Text('CLASE DE HOY',
                                  style: TextStyle(
                                      color: accent,
                                      fontSize: 10.5,
                                      letterSpacing: 1.2,
                                      fontWeight: FontWeight.w800)),
                            Text(lesson.title, style: theme.textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              unlocked
                                  ? '${lesson.wordIds.length} palabras'
                                  : 'Completa la clase de hoy para desbloquearla',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (unlocked) const Icon(CupertinoIcons.chevron_right, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Icono de cada unidad (solo presentación).
IconData _unitIcon(String unitId) {
  switch (unitId) {
    case 'u_primeros_pasos':
      return CupertinoIcons.textformat_abc;
    case 'u_saludos':
      return CupertinoIcons.hand_raised_fill;
    case 'u_to_be':
      return CupertinoIcons.person_fill;
    case 'u_info_personal':
      return CupertinoIcons.person_crop_circle_fill;
    case 'u_palabras_clave':
      return CupertinoIcons.link;
    case 'u_familia':
      return CupertinoIcons.person_2_fill;
    case 'u_casa':
      return CupertinoIcons.house_fill;
    case 'u_comida':
      return CupertinoIcons.cart_fill;
    case 'u_tiempo':
      return CupertinoIcons.clock_fill;
    case 'u_ciudad':
      return CupertinoIcons.map_fill;
    case 'u_verbos':
      return CupertinoIcons.arrow_right_circle_fill;
    case 'u_adjetivos':
      return CupertinoIcons.paintbrush_fill;
    case 'u_cuerpo':
      return CupertinoIcons.heart_fill;
    case 'u_pasado':
      return CupertinoIcons.time;
    case 'u_futuro':
      return CupertinoIcons.arrow_right_circle_fill;
    case 'u_comparar':
      return CupertinoIcons.arrow_up_arrow_down;
    case 'u_compras':
      return CupertinoIcons.bag_fill;
    case 'u_viajes':
      return CupertinoIcons.airplane;
    case 'u_salud':
      return CupertinoIcons.heart_circle_fill;
    case 'u_trabajo':
      return CupertinoIcons.briefcase_fill;
    case 'u_ocio':
      return CupertinoIcons.game_controller_solid;
    case 'u_opiniones':
      return CupertinoIcons.chat_bubble_2_fill;
    case 'u_comunicacion':
      return CupertinoIcons.phone_fill;
    case 'u_perfecto':
      return CupertinoIcons.checkmark_circle_fill;
    case 'u_pasado_perf':
      return CupertinoIcons.arrow_counterclockwise;
    case 'u_condicionales':
      return CupertinoIcons.question_circle_fill;
    case 'u_pasiva':
      return CupertinoIcons.arrow_2_squarepath;
    case 'u_indirecto':
      return CupertinoIcons.quote_bubble_fill;
    case 'u_relativas':
      return CupertinoIcons.link;
    case 'u_modales':
      return CupertinoIcons.lightbulb_fill;
    case 'u_phrasal':
      return CupertinoIcons.arrow_branch;
    case 'u_sociedad':
      return CupertinoIcons.globe;
    case 'u_tecnologia':
      return CupertinoIcons.device_laptop;
    case 'u_relaciones':
      return CupertinoIcons.person_2_fill;
    case 'u_vida_adulta':
      return CupertinoIcons.building_2_fill;
    // B2-ICONS-START
    case 'u_b2_enfasis':
      return CupertinoIcons.exclamationmark_bubble_fill;
    case 'u_b2_prep':
      return CupertinoIcons.arrow_branch;
    case 'u_b2_estilo':
      return CupertinoIcons.envelope_fill;
    case 'u_b2_condmix':
      return CupertinoIcons.arrow_branch;
    case 'u_b2_indirecto':
      return CupertinoIcons.quote_bubble_fill;
    case 'u_b2_pasiva':
      return CupertinoIcons.arrow_2_squarepath;
    case 'u_b2_deduccion':
      return CupertinoIcons.search;
    case 'u_b2_futuro':
      return CupertinoIcons.calendar;
    case 'u_b2_participio':
      return CupertinoIcons.textformat;
    case 'u_b2_conectores':
      return CupertinoIcons.link;
    case 'u_b2_phrasal':
      return CupertinoIcons.arrow_swap;
    case 'u_b2_modismos':
      return CupertinoIcons.smiley_fill;
    case 'u_b2_colocaciones':
      return CupertinoIcons.rectangle_on_rectangle;
    case 'u_b2_abstracto':
      return CupertinoIcons.lightbulb_fill;
    case 'u_b2_academico':
      return CupertinoIcons.book_fill;
    case 'u_b2_formacion':
      return CupertinoIcons.hammer_fill;
    case 'u_b2_verbos':
      return CupertinoIcons.arrow_right_circle_fill;
    case 'u_b2_adjetivos':
      return CupertinoIcons.paintbrush_fill;
    case 'u_b2_trabajo':
      return CupertinoIcons.briefcase_fill;
    case 'u_b2_finanzas':
      return CupertinoIcons.money_dollar_circle_fill;
    case 'u_b2_ley':
      return CupertinoIcons.hammer;
    case 'u_b2_politica':
      return CupertinoIcons.building_2_fill;
    case 'u_b2_medios':
      return CupertinoIcons.tv_fill;
    case 'u_b2_ciencia':
      return CupertinoIcons.lab_flask_solid;
    case 'u_b2_salud':
      return CupertinoIcons.heart_circle_fill;
    case 'u_b2_ambiente':
      return CupertinoIcons.leaf_arrow_circlepath;
    case 'u_b2_tech':
      return CupertinoIcons.device_laptop;
    case 'u_b2_educ':
      return CupertinoIcons.person_2_fill;
    case 'u_b2_sociedad':
      return CupertinoIcons.person_3_fill;
    case 'u_b2_emociones':
      return CupertinoIcons.heart_fill;
    case 'u_b2_arte':
      return CupertinoIcons.music_note_2;
    case 'u_b2_viajes':
      return CupertinoIcons.airplane;
    case 'u_b2_registro':
      return CupertinoIcons.pencil;
    // B2-ICONS-END
    // C1-ICONS-START
    case 'u_c1_gramatica':
      return CupertinoIcons.textformat;
    case 'u_c1_lexico':
      return CupertinoIcons.lightbulb_fill;
    case 'u_c1_mundo':
      return CupertinoIcons.globe;
    case 'u_c1_gram2':
      return CupertinoIcons.textformat;
    case 'u_c1_lex2':
      return CupertinoIcons.lightbulb_fill;
    case 'u_c1_ambitos':
      return CupertinoIcons.briefcase_fill;
    case 'u_c1_escritura':
      return CupertinoIcons.pencil;
    case 'u_c1_mente':
      return CupertinoIcons.person_2_fill;
    case 'u_c1_ciencia':
      return CupertinoIcons.lab_flask;
    case 'u_c1_naturaleza':
      return CupertinoIcons.leaf_arrow_circlepath;
    case 'u_c1_arte2':
      return CupertinoIcons.paintbrush_fill;
    case 'u_c1_vida':
      return CupertinoIcons.heart_fill;
    case 'u_c2_matiz':
      return CupertinoIcons.textformat_abc;
    case 'u_c2_retorica':
      return CupertinoIcons.quote_bubble_fill;
    case 'u_c2_idiom':
      return CupertinoIcons.chat_bubble_2_fill;
    case 'u_c2_academico':
      return CupertinoIcons.book_fill;
    case 'u_c2_negocios':
      return CupertinoIcons.chart_bar_fill;
    case 'u_c2_derecho':
      return CupertinoIcons.shield_fill;
    case 'u_c2_medicina':
      return CupertinoIcons.heart_circle_fill;
    case 'u_c2_tecno':
      return CupertinoIcons.bolt_fill;
    case 'u_c2_filosofia':
      return CupertinoIcons.lightbulb;
    case 'u_c2_historia':
      return CupertinoIcons.clock_fill;
    case 'u_c2_lengua':
      return CupertinoIcons.doc_text_fill;
    case 'u_c2_maestria':
      return CupertinoIcons.star_circle_fill;
    // C1-ICONS-END
    default:
      return CupertinoIcons.book_fill;
  }
}
