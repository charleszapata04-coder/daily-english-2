import 'package:flutter_test/flutter_test.dart';

import 'package:daily_english/data/passages.dart';
import 'package:daily_english/data/production_prompts.dart';
import 'package:daily_english/data/pronunciation_data.dart';
import 'package:daily_english/screens/practice/production_screen.dart';
import 'package:daily_english/services/answer_matcher.dart';

void main() {
  test('lecturas: ids únicos, preguntas válidas y vocabulario', () {
    final ids = Passages.all.map((p) => p.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final p in Passages.all) {
      expect(p.text.trim(), isNotEmpty, reason: p.id);
      expect(p.translation.trim(), isNotEmpty, reason: p.id);
      expect(p.questions.length, greaterThanOrEqualTo(2), reason: p.id);
      expect(p.vocab, isNotEmpty, reason: p.id);
      for (final q in p.questions) {
        expect(q.correct, inInclusiveRange(0, q.options.length - 1), reason: p.id);
      }
    }
  });

  test('producción: ids únicos y datos coherentes por tipo', () {
    final ids = ProductionPrompts.all.map((p) => p.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final p in ProductionPrompts.all) {
      if (p.kind == 'open') {
        expect(p.keywords, isNotEmpty, reason: p.id);
        expect(p.minWords, greaterThan(0), reason: p.id);
      } else {
        expect(p.answers, isNotEmpty, reason: p.id);
      }
      expect(p.model.trim(), isNotEmpty, reason: p.id);
    }
  });

  test('el modelo de una respuesta abierta cumple sus propios criterios', () {
    for (final p in ProductionPrompts.all.where((p) => p.kind == 'open')) {
      expect(OpenCheck.run(p, p.model).allOk, isTrue, reason: p.id);
    }
  });

  test('el modelo de traducir/completar es una respuesta aceptada', () {
    for (final p in ProductionPrompts.all.where((p) => p.kind != 'open')) {
      final candidate = p.kind == 'complete'
          ? p.sentence!.replaceFirst('___', p.answers.first).replaceAll(RegExp(r'\(.*?\)'), '')
          : p.model;
      final expected = p.kind == 'complete' ? [p.model] : p.answers;
      expect(AnswerMatcher.matches(candidate, expected), isTrue, reason: p.id);
      expect(AnswerMatcher.matches(p.model, p.kind == 'complete' ? [candidate] : p.answers),
          isTrue, reason: p.id);
    }
  });

  test('pronunciación: sílaba acentuada válida y pares completos', () {
    for (final w in PronunciationData.stress) {
      expect(w.stressed, inInclusiveRange(0, w.syllables.length - 1), reason: w.word);
      expect(w.syllables.join(), w.word, reason: w.word);
    }
    for (final p in PronunciationData.pairs) {
      expect(p.a, isNot(p.b));
    }
  });
}
