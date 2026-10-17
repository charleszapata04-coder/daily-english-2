import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../data/lesson_extras.dart';
import '../../data/dictionary_entries.dart';
import 'word_entry_screen.dart';
import '../../widgets/speak_button.dart';
import '../../data/word_emoji.dart';
import '../../models/lesson.dart';
import '../../models/vocabulary_word.dart';
import '../../models/word_progress.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/vocabulary_flip_card.dart';
import '../shell/main_shell.dart';
import '../../theme/app_icons.dart';

/// Pantalla de Vocabulario con las 3 secciones pedidas: palabras de HOY
/// (la clase actual), ANTERIOR (clases ya completadas, organizadas por
/// clase y con búsqueda) y PENDIENTES de repaso. Las tres leen
/// `AppState.wordProgress` — la misma fuente que usan la Clase y el
/// Repaso — así que nunca puede haber una palabra "fantasma" que
/// aparezca aquí pero no en Repaso, o viceversa.
class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key});

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 3, vsync: this);
  final TextEditingController _searchController = TextEditingController();
  int _mode = 0; // 0 = Frases (principal), 1 = Palabras

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vocabulario'),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(_mode == 1 ? 108 : 56),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<int>(
                    groupValue: _mode,
                    children: const {
                      0: Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Frases')),
                      1: Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Palabras')),
                      2: Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('Diccionario')),
                    },
                    onValueChanged: (v) => setState(() => _mode = v ?? 0),
                  ),
                ),
              ),
              if (_mode == 1)
                TabBar(
                  controller: _tabController,
                  tabs: const [
                    Tab(text: 'Hoy'),
                    Tab(text: 'Anterior'),
                    Tab(text: 'Pendientes'),
                  ],
                ),
            ],
          ),
        ),
      ),
      body: _mode == 0
          ? _PhrasesTab(appState: appState)
          : _mode == 2
          ? _DictTab(appState: appState)
          : TabBarView(
              controller: _tabController,
              children: [
                _TodayTab(appState: appState),
                _PreviousTab(appState: appState, searchController: _searchController),
                _PendingTab(appState: appState),
              ],
            ),
    );
  }
}

/// Diccionario: palabras con ficha completa y mini-clase.
class _DictTab extends StatefulWidget {
  final AppState appState;
  const _DictTab({required this.appState});

  @override
  State<_DictTab> createState() => _DictTabState();
}

class _DictTabState extends State<_DictTab> {
  String _q = '';
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final app = widget.appState;
    final q = _q.trim().toLowerCase();
    final list = [
      for (final e in DictionaryData.entries)
        if ((_filter == 'all' ||
                (_filter == 'v' && e.kind == 'v') ||
                (_filter == 'n' && e.kind == 'n') ||
                (_filter == 'adj' && (e.kind == 'adj' || e.kind == 'adv')) ||
                (_filter == 'fav' && app.isFavorite(e.id))) &&
            (q.isEmpty || e.en.toLowerCase().contains(q) || e.es.toLowerCase().contains(q)))
          e
    ];
    Widget chip(String v, String label) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(label),
            selected: _filter == v,
            onSelected: (_) => setState(() => _filter = v),
          ),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text('${DictionaryData.entries.length} palabras con ficha',
            style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          '${app.dictDoneCount} mini-clases completadas. Cada palabra trae su pasado, '
          'frases en presente, pasado y futuro, y frases por contexto.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(
            hintText: 'Buscar en inglés o español...',
            prefixIcon: Icon(CupertinoIcons.search),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            chip('all', 'Todas'),
            chip('v', 'Verbos'),
            chip('n', 'Sustantivos'),
            chip('adj', 'Adj. y adv.'),
            chip('fav', 'Favoritas'),
          ]),
        ),
        const SizedBox(height: 8),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(child: Text('Sin resultados.')),
          ),
        for (final e in list)
          AppCard(
            onTap: () => Navigator.of(context).push(
              CupertinoPageRoute(builder: (_) => WordEntryScreen(entry: e)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.en,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      Text(
                        e.isVerb ? '${e.es} · ${e.past}' : e.es,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (app.isDictDone(e.id))
                  const Icon(CupertinoIcons.checkmark_seal_fill,
                      color: AppColors.success, size: 20),
                SpeakButton(text: e.en, size: 20),
                const Icon(CupertinoIcons.chevron_right, size: 16),
              ],
            ),
          ),
      ],
    );
  }
}

/// Frases reales de los nativos de las clases desbloqueadas (foco principal).
class _PhrasesTab extends StatefulWidget {
  final AppState appState;
  const _PhrasesTab({required this.appState});

  @override
  State<_PhrasesTab> createState() => _PhrasesTabState();
}

class _PhrasesTabState extends State<_PhrasesTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unlocked = widget.appState.unlockedLessonIds;
    final lessons = [
      for (final l in DemoContent.allLessons.reversed)
        if (unlocked.contains(l.id) && LessonExtras.of(l.id) != null) l
    ];
    final q = _query.trim().toLowerCase();
    var total = 0;
    final groups = <Widget>[];
    for (final l in lessons) {
      final all = LessonExtras.of(l.id)!.dialog;
      total += all.length;
      final rows = [
        for (final d in all)
          if (q.isEmpty || d.$1.toLowerCase().contains(q) || d.$2.toLowerCase().contains(q)) d
      ];
      if (rows.isEmpty) continue;
      groups.add(Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text('${l.levelCode} · ${l.title}', style: theme.textTheme.titleSmall),
      ));
      for (final d in rows) {
        groups.add(AppCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.$1,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(d.$2, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              SpeakButton(text: d.$1),
              SpeakButton(text: d.$1, slow: true),
            ],
          ),
        ));
        groups.add(const SizedBox(height: 8));
      }
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text('$total frases reales', style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Lo que dicen los nativos, de las clases que ya desbloqueaste. '
          'Escúchalas, repítelas y úsalas.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Buscar frase...',
            prefixIcon: Icon(CupertinoIcons.search),
          ),
        ),
        if (groups.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(child: Text('Sin resultados.')),
          ),
        ...groups,
      ],
    );
  }
}

/// A. Vocabulario de hoy: todas las palabras de la clase actual (20 si
/// la clase trae 20), con su progreso real, no una copia estática.
class _TodayTab extends StatelessWidget {
  final AppState appState;
  const _TodayTab({required this.appState});

  @override
  Widget build(BuildContext context) {
    final lesson = appState.nextLesson;
    final wordIds = appState.todayWordIds;
    final theme = Theme.of(context);
    if (wordIds.isEmpty) {
      return const _EmptyHint(
        icon: CupertinoIcons.book_fill,
        text: 'Esta clase no tiene palabras nuevas asignadas.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(lesson.title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          '${wordIds.length} palabra${wordIds.length == 1 ? "" : "s"} nueva${wordIds.length == 1 ? "" : "s"} de esta clase',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        ...wordIds.map((id) {
          final word = DemoContent.wordById(id);
          if (word == null) return const SizedBox.shrink();
          return _WordRow(word: word, progress: appState.progressForWord(id));
        }),
      ],
    );
  }
}

/// B. Vocabulario anterior: clases ya completadas, agrupadas, con
/// buscador. Nunca incluye la clase de hoy ni clases futuras.
class _PreviousTab extends StatefulWidget {
  final AppState appState;
  final TextEditingController searchController;
  const _PreviousTab({required this.appState, required this.searchController});

  @override
  State<_PreviousTab> createState() => _PreviousTabState();
}

class _PreviousTabState extends State<_PreviousTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final appState = widget.appState;
    final lessons = appState.previousUnlockedLessons;
    final theme = Theme.of(context);

    if (lessons.isEmpty) {
      return const _EmptyHint(
        icon: CupertinoIcons.clock_fill,
        text: 'Todavía no completaste ninguna clase. Cuando completes la '
            'primera, su vocabulario aparecerá aquí.',
      );
    }

    final query = _query.trim().toLowerCase();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: TextField(
            controller: widget.searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Buscar palabra...',
              prefixIcon: Icon(CupertinoIcons.search),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              for (final lesson in lessons.reversed)
                _buildLessonGroup(context, theme, appState, lesson, query),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLessonGroup(
    BuildContext context,
    ThemeData theme,
    AppState appState,
    Lesson lesson,
    String query,
  ) {
    final words = lesson.wordIds
        .map((id) => DemoContent.wordById(id))
        .whereType<VocabularyWord>()
        .where((w) =>
            query.isEmpty ||
            w.english.toLowerCase().contains(query) ||
            w.spanish.toLowerCase().contains(query))
        .toList();
    if (words.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lesson.title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ...words.map((word) => _WordRow(
                word: word,
                progress: appState.progressForWord(word.id),
              )),
        ],
      ),
    );
  }
}

/// C. Pendientes de repaso: cuántas vencidas y cuántas nuevas, con
/// acceso directo a la sesión de repaso. Nunca marca nada como
/// recordado desde aquí: solo informa y navega.
class _PendingTab extends StatelessWidget {
  final AppState appState;
  const _PendingTab({required this.appState});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final due = appState.dueReviewWordIds;
    final news = appState.newWordIdsToday;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(CupertinoIcons.arrow_clockwise, color: AppColors.info),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('En revisión (ya vencidas)', style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                due.isEmpty
                    ? 'No tienes repasos vencidos ahora mismo.'
                    : 'Tienes ${due.length} palabra${due.length == 1 ? "" : "s"} con repaso vencido.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(CupertinoIcons.sparkles, color: AppColors.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Nuevas de la clase de hoy', style: theme.textTheme.titleMedium),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                news.isEmpty
                    ? 'Ya calificaste todas las palabras nuevas de esta clase.'
                    : '${news.length} palabra${news.length == 1 ? "" : "s"} nueva${news.length == 1 ? "" : "s"} esperando su primer repaso.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: (due.isEmpty && news.isEmpty) ? 'No hay nada pendiente' : 'Ir a repasar',
          trailingIcon: CupertinoIcons.forward,
          onPressed: (due.isEmpty && news.isEmpty)
              ? null
              : () => MainShellNavigator.of(context)?.goTo(3),
        ),
      ],
    );
  }
}

/// Fila de una palabra en las listas A/B. Al tocarla, abre el detalle
/// (tarjeta con volteo) en una hoja inferior; nunca cambia su progreso
/// solo por abrirla (ver nota en WordProgress.isNew).
class _WordRow extends StatelessWidget {
  final VocabularyWord word;
  final WordProgress? progress;
  const _WordRow({required this.word, required this.progress});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        onTap: () => _openDetail(context),
        child: Row(
          children: [
            if (WordEmoji.of(word.id) != null) ...[
              IconBadge(WordEmoji.of(word.id)!, size: 42),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(word.english, style: theme.textTheme.titleMedium),
                  Text(word.spanish, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            _StatusChip(progress: progress),
          ],
        ),
      ),
    );
  }

  void _openDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _WordDetailSheet(word: word, wordId: word.id),
    );
  }
}

class _WordDetailSheet extends StatelessWidget {
  final VocabularyWord word;
  final String wordId;
  const _WordDetailSheet({required this.word, required this.wordId});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final progress = appState.progressForWord(wordId);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Theme.of(context).dividerTheme.color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          VocabularyFlipCard(word: word),
          const SizedBox(height: 16),
          PrimaryButton(
            label: (progress?.practiced ?? false) ? 'Practicada' : 'Marcar practicada',
            trailingIcon: (progress?.practiced ?? false) ? CupertinoIcons.checkmark_alt : null,
            onPressed: (progress?.practiced ?? false)
                ? null
                : () => context.read<AppState>().markWordPracticed(wordId),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final WordProgress? progress;
  const _StatusChip({required this.progress});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (progress) {
      null => ('Bloqueada', AppColors.lightTextSecondary),
      WordProgress p when p.isEstablished => ('Establecida', AppColors.success),
      WordProgress p when p.isNew => ('Nueva', AppColors.info),
      _ => ('Aprendiendo', AppColors.warning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 11),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final IconData icon;
  final String text;
  const _EmptyHint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.lightTextSecondary, size: 48),
            const SizedBox(height: 14),
            Text(text, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
