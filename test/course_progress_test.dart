import 'package:flutter_test/flutter_test.dart';

import 'package:daily_english/services/course_progress.dart';

void main() {
  final lessons = [
    const LessonLike(id: 'l1', wordIds: ['w1', 'w2', 'w3']),
    const LessonLike(id: 'l2', wordIds: ['w3', 'w4']), // w3 se repite como refuerzo
    const LessonLike(id: 'l3', wordIds: ['w5']),
  ];

  group('CourseProgress.nextLessonId', () {
    test('sin nada completado, la clase de hoy es la primera', () {
      expect(CourseProgress.nextLessonId(lessons, {}), 'l1');
    });

    test('al completar l1, la clase de hoy pasa a ser l2', () {
      expect(CourseProgress.nextLessonId(lessons, {'l1'}), 'l2');
    });

    test('con todo completado, se repite la última para repasar', () {
      expect(CourseProgress.nextLessonId(lessons, {'l1', 'l2', 'l3'}), 'l3');
    });
  });

  group('CourseProgress.unlockedLessonIds', () {
    test(
      'caso de prueba #1 del encargo: solo l1 desbloqueada, l2 y l3 no aparecen',
      () {
        final unlocked = CourseProgress.unlockedLessonIds(lessons, {});
        expect(unlocked, ['l1']);
        expect(unlocked, isNot(contains('l2')));
        expect(unlocked, isNot(contains('l3')));
      },
    );

    test(
      'caso de prueba #3 del encargo: al desbloquear l2, se conserva l1',
      () {
        final unlocked = CourseProgress.unlockedLessonIds(lessons, {'l1'});
        expect(unlocked, ['l1', 'l2']);
        expect(unlocked, isNot(contains('l3')));
      },
    );
  });

  group('CourseProgress.unlockedWordIds', () {
    test(
      'caso de prueba #6 del encargo: palabras de clases futuras nunca aparecen',
      () {
        final words = CourseProgress.unlockedWordIds(lessons, {});
        expect(words, {'w1', 'w2', 'w3'});
        expect(words, isNot(contains('w4')));
        expect(words, isNot(contains('w5')));
      },
    );

    test('al completar l1, se agregan las palabras de l2 (incluida la repetida)', () {
      final words = CourseProgress.unlockedWordIds(lessons, {'l1'});
      expect(words, {'w1', 'w2', 'w3', 'w4'});
    });
  });

  group('CourseProgress.wordOrigins', () {
    test('una palabra repetida en varias clases se asigna a la PRIMERA', () {
      final origins = CourseProgress.wordOrigins(lessons);
      expect(origins['w3'], 'l1');
      expect(origins['w4'], 'l2');
      expect(origins['w1'], 'l1');
    });
  });
}
