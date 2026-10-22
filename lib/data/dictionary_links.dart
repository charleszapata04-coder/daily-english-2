import '../models/vocabulary_word.dart';
import 'dictionary_entries.dart';

/// Puente entre el diccionario (3000 palabras, ids "d_<palabra>") y el
/// repaso espaciado: convierte una ficha en VocabularyWord para que
/// Repaso, Escucha y Repaso rápido la traten como cualquier otra palabra.
class DictionaryLinks {
  DictionaryLinks._();

  static final Map<String, DictEntry> _byId = {
    for (final e in DictionaryData.entries) e.id: e,
  };

  static bool isDictId(String id) => id.startsWith('d_');

  static DictEntry? entry(String id) => _byId[id];

  static VocabularyWord? word(String id) {
    final e = _byId[id];
    if (e == null) return null;
    return VocabularyWord(
      id: id,
      english: e.en,
      spanish: e.es,
      phonetic: '',
      exampleEn: e.present.$1,
      exampleEs: e.present.$2,
    );
  }

  /// Las 3 frases base + los 3 contextos de la ficha.
  static List<ExampleSentence>? sentences(String id) {
    final e = _byId[id];
    if (e == null) return null;
    return [
      ExampleSentence(e.present.$1, e.present.$2),
      ExampleSentence(e.pastEx.$1, e.pastEx.$2, true),
      ExampleSentence(e.future.$1, e.future.$2),
      for (final c in e.contexts) ExampleSentence(c.$2, c.$3),
    ];
  }
}
