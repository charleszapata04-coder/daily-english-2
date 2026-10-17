import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/demo_content.dart';
import '../../data/word_contexts.dart';
import '../../data/word_emoji.dart';
import '../../models/vocabulary_word.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/marked_text.dart';
import '../../widgets/speak_button.dart';
import '../../theme/app_icons.dart';

/// Diccionario propio: busca entre las palabras ya desbloqueadas (inglés
/// o español), con audio, emoji, ejemplos y favoritas.
class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  String _q = '';
  bool _onlyFav = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final unlocked = app.unlockedWordIds;
    final q = _q.trim().toLowerCase();
    final words = DemoContent.words.where((w) {
      if (!unlocked.contains(w.id)) return false;
      if (_onlyFav && !app.isFavorite(w.id)) return false;
      if (q.isEmpty) return true;
      return w.english.toLowerCase().contains(q) || w.spanish.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => a.english.toLowerCase().compareTo(b.english.toLowerCase()));

    return Scaffold(
      appBar: AppBar(title: const Text('Diccionario')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: const InputDecoration(
                  hintText: 'Buscar en inglés o español',
                  prefixIcon: Icon(CupertinoIcons.search),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Todas'),
                    selected: !_onlyFav,
                    onSelected: (_) => setState(() => _onlyFav = false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Favoritas'),
                    selected: _onlyFav,
                    onSelected: (_) => setState(() => _onlyFav = true),
                  ),
                  const Spacer(),
                  Text('${words.length}', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Expanded(
              child: words.isEmpty
                  ? Center(
                      child: Text(
                        _onlyFav ? 'Aún no tienes favoritas.' : 'Sin resultados.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                      itemCount: words.length,
                      itemBuilder: (_, i) => _Row(word: words[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final VocabularyWord word;
  const _Row({required this.word});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final theme = Theme.of(context);
    final fav = app.isFavorite(word.id);
    final emoji = WordEmoji.of(word.id);
    return ListTile(
      leading: emoji == null ? null : IconBadge(emoji, size: 40),
      title: Text(word.english, style: theme.textTheme.titleMedium),
      subtitle: Text(word.spanish),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SpeakButton(text: word.english),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(
              fav ? CupertinoIcons.star_fill : CupertinoIcons.star,
              color: fav ? AppColors.warning : theme.hintColor,
            ),
            onPressed: () => context.read<AppState>().toggleFavorite(word.id),
          ),
        ],
      ),
      onTap: () => showModalBottomSheet(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => _Detail(word: word),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  final VocabularyWord word;
  const _Detail({required this.word});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contexts = WordContexts.forWord(word);
    final past = WordContexts.pastForms[word.id];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(word.english, style: theme.textTheme.headlineMedium)),
                SpeakButton(text: word.english, size: 28),
                SpeakButton(text: word.english, slow: true, size: 28),
              ],
            ),
            Text(word.phonetic, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(
              past == null ? word.spanish : '${word.spanish} · pasado: $past',
              style: theme.textTheme.titleMedium?.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            for (final c in contexts)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarkedText(c.en, style: theme.textTheme.bodyLarge!, boldColor: AppColors.primary),
                          Text(MarkedText.plain(c.es), style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    SpeakButton(text: MarkedText.plain(c.en), size: 20),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
