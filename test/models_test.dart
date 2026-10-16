import 'package:flutter_test/flutter_test.dart';

import 'package:daily_english/models/exercise.dart';
import 'package:daily_english/models/lesson_progress.dart';

void main() {
  group('Exercise', () {
    test('isCorrect compara contra el índice correcto, no por azar', () {
      const exercise = Exercise(
        id: 'e1',
        prompt: '¿Qué significa "hello"?',
        options: ['Adiós', 'Hola', 'Gracias'],
        correctIndex: 1,
      );

      expect(exercise.isCorrect(1), isTrue);
      expect(exercise.isCorrect(0), isFalse);
      expect(exercise.isCorrect(2), isFalse);
    });
  });

  group('LessonProgress', () {
    test('accuracy se calcula correctamente', () {
      const progress = LessonProgress(
        lessonId: 'l1',
        completed: true,
        exercisesTotal: 4,
        exercisesCorrect: 3,
      );
      expect(progress.accuracy, 0.75);
    });

    test('accuracy es 0 cuando no hay ejercicios (evita división por cero)', () {
      const progress = LessonProgress(
        lessonId: 'l1',
        completed: false,
        exercisesTotal: 0,
        exercisesCorrect: 0,
      );
      expect(progress.accuracy, 0);
    });

    test('toJson / fromJson preservan los datos', () {
      final original = LessonProgress(
        lessonId: 'l1',
        completed: true,
        exercisesTotal: 4,
        exercisesCorrect: 4,
        completedAt: DateTime(2026, 1, 1),
      );
      final restored = LessonProgress.fromJson(original.toJson());

      expect(restored.lessonId, original.lessonId);
      expect(restored.completed, original.completed);
      expect(restored.exercisesTotal, original.exercisesTotal);
      expect(restored.exercisesCorrect, original.exercisesCorrect);
      expect(restored.completedAt, original.completedAt);
    });
  });
}
