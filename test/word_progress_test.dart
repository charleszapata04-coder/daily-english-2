import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import 'package:daily_english/models/word_progress.dart';
import 'package:daily_english/services/fsrs_service.dart';

void main() {
  group('WordProgress.newCard', () {
    test('una tarjeta recién desbloqueada es "nueva" y no tiene repaso vencido', () {
      final progress = WordProgress.newCard(
        wordId: 'w_hello',
        originLessonId: 'l_c1',
        unlockedAt: DateTime(2026, 1, 1),
      );

      expect(progress.isNew, isTrue);
      expect(progress.isDueForReview(DateTime(2026, 1, 2)), isFalse);
      expect(progress.isEstablished, isFalse);
    });
  });

  group('WordProgress.toJson / fromJson', () {
    test('conserva todos los datos tras guardar y volver a cargar (cierre y reapertura de la app)', () {
      final service = FsrsService();
      var progress = WordProgress.newCard(
        wordId: 'w_hello',
        originLessonId: 'l_c1',
        unlockedAt: DateTime(2026, 1, 1),
      );
      final updatedCard = service.review(progress.card, fsrs.Rating.good, at: DateTime(2026, 1, 2));
      progress = progress.copyWith(card: updatedCard, practiced: true);

      final restored = WordProgress.fromJson(progress.toJson());

      expect(restored.wordId, progress.wordId);
      expect(restored.originLessonId, progress.originLessonId);
      expect(restored.unlockedAt, progress.unlockedAt);
      expect(restored.practiced, isTrue);
      expect(restored.card.state, progress.card.state);
      expect(restored.card.stability, progress.card.stability);
      expect(restored.card.difficulty, progress.card.difficulty);
      expect(restored.card.due, progress.card.due);
      expect(restored.card.lastReview, progress.card.lastReview);
      expect(restored.isNew, isFalse);
    });
  });

  group('WordProgress.isDueForReview', () {
    test('una tarjeta calificada con vencimiento futuro no está vencida todavía', () {
      final service = FsrsService();
      var progress = WordProgress.newCard(
        wordId: 'w_hello',
        originLessonId: 'l_c1',
        unlockedAt: DateTime(2026, 1, 1),
      );
      final now = DateTime(2026, 1, 1);
      final updatedCard = service.review(progress.card, fsrs.Rating.easy, at: now);
      progress = progress.copyWith(card: updatedCard);

      expect(progress.isDueForReview(now), isFalse);
      expect(progress.isDueForReview(updatedCard.due.add(const Duration(days: 1))), isTrue);
    });
  });
}
