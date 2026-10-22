import 'package:daily_english/data/placement_test.dart';
import 'package:daily_english/data/word_emoji.dart';
import 'package:daily_english/data/demo_content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<int?> answers(int correctPerLevel) {
    final seen = <String, int>{};
    return PlacementTest.questions.map((q) {
      final n = seen[q.level] = (seen[q.level] ?? 0) + 1;
      return n <= correctPerLevel ? q.correct : (q.correct + 1) % q.options.length;
    }).toList();
  }

  test('35 preguntas, 5 por nivel, índices correctos válidos', () {
    expect(PlacementTest.questions.length, 35);
    for (final l in PlacementTest.levels) {
      expect(PlacementTest.questions.where((q) => q.level == l).length, 5);
    }
    for (final q in PlacementTest.questions) {
      expect(q.correct, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('el nivel recomendado es el primero que no se supera (3 de 5)', () {
    expect(PlacementTest.recommendedLevel(answers(0)), 'A0');
    expect(PlacementTest.recommendedLevel(answers(2)), 'A0');
    expect(PlacementTest.recommendedLevel(answers(3)), 'C2');
    expect(PlacementTest.recommendedLevel(answers(5)), 'C2');
  });

  test('las clases de inicio de cada nivel existen', () {
    for (final id in PlacementTest.startLesson.values) {
      expect(DemoContent.lessonById(id), isNotNull);
    }
  });

  test('todos los emojis apuntan a palabras que existen', () {
    for (final id in WordEmoji.byId.keys) {
      expect(DemoContent.wordById(id), isNotNull, reason: id);
    }
  });
}
