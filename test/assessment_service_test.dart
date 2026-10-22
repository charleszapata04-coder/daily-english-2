import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import 'package:daily_english/data/demo_content.dart';
import 'package:daily_english/models/exercise.dart';
import 'package:daily_english/models/word_progress.dart';
import 'package:daily_english/services/assessment_service.dart';
import 'package:daily_english/services/fsrs_service.dart';

void main() {
  WordProgress word(String id, DateTime unlocked, {bool practiced = false}) =>
      WordProgress.newCard(wordId: id, originLessonId: 'l_c1', unlockedAt: unlocked)
          .copyWith(practiced: practiced);

  test('una palabra vista una sola vez NO cuenta como recordada', () {
    final svc = FsrsService();
    var p = word('w_a', DateTime(2026, 1, 1));
    p = p.copyWith(card: svc.review(p.card, fsrs.Rating.good, at: DateTime(2026, 1, 2)));
    expect(AssessmentService.isRemembered(p), isFalse);
  });

  test('mastery cuenta desbloqueadas, practicadas y recordadas', () {
    final words = [
      word('w_a', DateTime(2026, 1, 1)),
      word('w_b', DateTime(2026, 1, 1), practiced: true),
    ];
    final m = AssessmentService.mastery(
      lessonsTotal: 10,
      lessonsSeenIds: {'l1', 'l2'},
      lessonsCompletedIds: {'l1'},
      words: words,
    );
    expect(m.wordsUnlocked, 2);
    expect(m.wordsPracticed, 1);
    expect(m.wordsRemembered, 0);
    expect(m.lessonsSeen, 2);
    expect(m.lessonsPracticed, 1);
  });

  test('la prueba de unidad usa solo opción múltiple/escribir y es reproducible', () {
    final lessons = DemoContent.allLessons.take(5).toList();
    final a = AssessmentService.buildUnitTest(lessons, seed: 3);
    final b = AssessmentService.buildUnitTest(lessons, seed: 3);
    expect(a.map((e) => e.id).toList(), b.map((e) => e.id).toList());
    expect(a.length, lessThanOrEqualTo(10));
    expect(a.every((e) => e.type == ExerciseType.choice || e.type == ExerciseType.typing), isTrue);
  });

  test('comprobación diferida: solo palabras con 7+ días y practicadas', () {
    final now = DateTime(2026, 3, 1);
    final words = [
      word('w_old', DateTime(2026, 2, 1), practiced: true),
      word('w_new', DateTime(2026, 2, 28), practiced: true),
      word('w_unpracticed', DateTime(2026, 2, 1)),
      word('d_dict', DateTime(2026, 2, 1), practiced: true),
    ];
    expect(AssessmentService.delayedWordIds(words, now), ['w_old']);
  });

  test('las recomendaciones siguen las reglas', () {
    final r = AssessmentService.recommendations(
      dueReviews: 12,
      skillAccuracy: {'listening': 0.4, 'reading': null},
      skillEvents: {'listening': 8, 'reading': 0},
      topErrorLabel: 'ortografía',
    );
    expect(r.first, contains('12 repasos vencidos'));
    expect(r.any((e) => e.contains('escucha')), isTrue);
    expect(r.length, lessThanOrEqualTo(4));
    final ok = AssessmentService.recommendations(
      dueReviews: 0,
      skillAccuracy: {'listening': 0.9},
      skillEvents: {'listening': 8, 'reading': 3},
      topErrorLabel: null,
    );
    expect(ok.single, contains('Vas bien'));
  });
}
