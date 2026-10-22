import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daily_english/models/word_progress.dart';
import 'package:daily_english/services/fsrs_service.dart';
import 'package:daily_english/services/storage_service.dart';

void main() {
  final svc = FsrsService();
  WordProgress fresh(String id) => WordProgress.newCard(
      wordId: id, originLessonId: 'l_c1', unlockedAt: DateTime(2026, 1, 1));

  test('"Bien" repite a los 15 min; el segundo "Bien" vence al día siguiente', () {
    final t0 = DateTime(2026, 1, 1, 9);
    var p = fresh('w_a');
    p = p.copyWith(card: svc.review(p.card, fsrs.Rating.good, at: t0));
    expect(p.isDueForReview(t0.add(const Duration(minutes: 10))), isFalse);
    expect(p.isDueForReview(t0.add(const Duration(minutes: 16))), isTrue);

    final t1 = t0.add(const Duration(minutes: 16));
    p = p.copyWith(card: svc.review(p.card, fsrs.Rating.good, at: t1));
    expect(p.isDueForReview(t1.add(const Duration(hours: 12))), isFalse);
    expect(p.isDueForReview(t1.add(const Duration(days: 1, minutes: 1))), isTrue);
  });

  test('cambio de día: una tarjeta vencida hace varios días sigue vencida', () {
    final t0 = DateTime(2026, 1, 1, 9);
    var p = fresh('w_a');
    p = p.copyWith(card: svc.review(p.card, fsrs.Rating.good, at: t0));
    expect(p.isDueForReview(DateTime(2026, 1, 10)), isTrue);
  });

  test('una tarjeta nueva nunca cuenta como repaso vencido', () {
    expect(fresh('w_a').isDueForReview(DateTime(2030, 1, 1)), isFalse);
  });

  test('fallar una tarjeta ya graduada la vuelve a poner pronto', () {
    final t0 = DateTime(2026, 1, 1, 9);
    var p = fresh('w_a');
    p = p.copyWith(card: svc.review(p.card, fsrs.Rating.good, at: t0));
    p = p.copyWith(
        card: svc.review(p.card, fsrs.Rating.good, at: t0.add(const Duration(minutes: 15))));
    final t1 = DateTime(2026, 1, 3, 9);
    final again = svc.review(p.card, fsrs.Rating.again, at: t1);
    expect(again.due.difference(t1).inHours, lessThan(24));
  });

  test('persistencia: el progreso sobrevive a cerrar y abrir la app', () async {
    SharedPreferences.setMockInitialValues({});
    final t0 = DateTime(2026, 1, 1, 9);
    var p = fresh('w_a');
    p = p.copyWith(card: svc.review(p.card, fsrs.Rating.good, at: t0), practiced: true);

    final storageA = StorageService();
    await storageA.writeWordProgress(p.wordId, p.toJson());
    await storageA.flush();

    final storageB = StorageService(); // "nueva sesión"
    final all = await storageB.readAllWordProgress();
    final restored = WordProgress.fromJson(Map<String, dynamic>.from(all['w_a'] as Map));
    expect(restored.practiced, isTrue);
    expect(restored.card.due, p.card.due);
    expect(restored.isNew, isFalse);
  });

  test('no se duplican tarjetas al guardar la misma palabra dos veces', () async {
    SharedPreferences.setMockInitialValues({});
    final s = StorageService();
    await s.writeWordProgress('w_a', fresh('w_a').toJson());
    await s.writeWordProgress('w_a', fresh('w_a').toJson());
    expect((await s.readAllWordProgress()).length, 1);
  });
}
