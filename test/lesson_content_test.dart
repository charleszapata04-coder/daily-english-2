import 'package:flutter_test/flutter_test.dart';

import 'package:daily_english/data/demo_content.dart';
import 'package:daily_english/data/word_contexts.dart';
import 'package:daily_english/models/exercise.dart';

void main() {
  group('Contenido de las clases A0', () {
    final lessons = DemoContent.allLessons;

    test('cada clase tiene al menos 5 secciones y 8 ejercicios', () {
      for (final l in lessons) {
        expect(l.sections.length, greaterThanOrEqualTo(5), reason: l.id);
        expect(l.exercises.length, greaterThanOrEqualTo(8), reason: l.id);
      }
    });

    test('los ejercicios tienen respuesta válida, opciones únicas e ids únicos', () {
      for (final l in lessons) {
        final ids = <String>{};
        for (final e in l.exercises) {
          expect(ids.add(e.id), isTrue, reason: 'id repetido ${e.id}');
          switch (e.type) {
            case ExerciseType.choice:
              expect(e.options.toSet().length, e.options.length, reason: e.id);
              expect(e.correctIndex, inInclusiveRange(0, e.options.length - 1));
            case ExerciseType.typing:
              expect(e.answer, isNotEmpty, reason: e.id);
            case ExerciseType.order:
              expect(e.tokens.length, greaterThanOrEqualTo(2), reason: e.id);
            case ExerciseType.match:
              expect(e.pairs.length, greaterThanOrEqualTo(3), reason: e.id);
          }
          expect(e.explanation, isNotNull, reason: e.id);
        }
      }
    });

    test('el catálogo tiene unas 2000 palabras sin ids repetidos y todas las clases las referencian bien', () {
      final ids = DemoContent.words.map((w) => w.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(ids.length, greaterThanOrEqualTo(2000));
      for (final l in lessons) {
        for (final id in l.wordIds) {
          expect(DemoContent.wordById(id), isNotNull, reason: '${l.id}: $id');
        }
      }
      final inUnits = DemoContent.units.expand((u) => u.lessonIds).toList();
      expect(inUnits.length, lessons.length);
      expect(DemoContent.course.totalLessons, lessons.length);
    });

    test('cada palabra tiene >=4 frases con la palabra marcada; los verbos tienen pasado', () {
      for (final w in DemoContent.words) {
        final contexts = WordContexts.forWord(w);
        expect(contexts.length, greaterThanOrEqualTo(4), reason: w.id);
        expect(contexts.map((c) => c.en).toSet().length, contexts.length, reason: w.id);
        for (final c in contexts) {
          expect(c.en.trim(), isNotEmpty, reason: w.id);
          expect(c.es.trim(), isNotEmpty, reason: w.id);
          expect('*'.allMatches(c.en).length, 2, reason: '${w.id}: ${c.en}');
        }
        if (WordContexts.pastForms.containsKey(w.id)) {
          expect(contexts.where((c) => c.past).length, greaterThanOrEqualTo(2), reason: w.id);
        }
      }
    });

    test('no quedan emojis de ❌/✅ en el texto', () {
      for (final l in lessons) {
        for (final s in l.sections) {
          expect(s.body.contains('❌') || s.body.contains('✅'), isFalse, reason: l.id);
        }
      }
    });
  });
}
