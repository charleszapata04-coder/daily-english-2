import 'package:flutter_test/flutter_test.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import 'package:daily_english/services/fsrs_service.dart';

void main() {
  late FsrsService service;

  setUp(() {
    service = FsrsService();
  });

  fsrs.Card newCard() => fsrs.Card(cardId: 1);

  group('FsrsService.review', () {
    test('calificar una tarjeta nueva registra lastReview y programa un vencimiento futuro', () {
      final now = DateTime.now();
      final result = service.review(newCard(), fsrs.Rating.good, at: now);

      expect(result.lastReview, isNotNull);
      expect(result.due.isAfter(now) || result.due.isAtSameMomentAs(now), isTrue);
      expect(result.stability, isNotNull);
      expect(result.difficulty, isNotNull);
    });

    test('"Otra vez" nunca programa un vencimiento más lejano que "Fácil"', () {
      final now = DateTime.now();
      final again = service.review(newCard(), fsrs.Rating.again, at: now);
      final easy = service.review(newCard(), fsrs.Rating.easy, at: now);

      expect(
        again.due.isBefore(easy.due) || again.due.isAtSameMomentAs(easy.due),
        isTrue,
      );
    });

    test('dos tarjetas con historiales distintos terminan con vencimientos distintos', () {
      final now = DateTime.now();
      var cardA = newCard();
      var cardB = newCard();

      // cardA: siempre "Fácil" (debería crecer más rápido que cardB).
      cardA = service.review(cardA, fsrs.Rating.easy, at: now);
      cardA = service.review(cardA, fsrs.Rating.easy, at: now.add(const Duration(days: 2)));

      // cardB: siempre "Difícil".
      cardB = service.review(cardB, fsrs.Rating.hard, at: now);
      cardB = service.review(cardB, fsrs.Rating.hard, at: now.add(const Duration(days: 2)));

      expect(cardA.due.isAfter(cardB.due), isTrue);
    });

    test('una tarjeta que pasó por "Bien" varias veces entra en estado Review', () {
      final now = DateTime.now();
      var card = newCard();
      card = service.review(card, fsrs.Rating.good, at: now);
      card = service.review(card, fsrs.Rating.good, at: now.add(const Duration(days: 2)));
      card = service.review(card, fsrs.Rating.good, at: now.add(const Duration(days: 8)));

      expect(card.state, fsrs.State.review);
    });

    test('un fallo ("Otra vez") después de estar en Review mueve a Relearning', () {
      final now = DateTime.now();
      var card = newCard();
      card = service.review(card, fsrs.Rating.good, at: now);
      card = service.review(card, fsrs.Rating.good, at: now.add(const Duration(days: 2)));
      card = service.review(card, fsrs.Rating.good, at: now.add(const Duration(days: 8)));
      expect(card.state, fsrs.State.review);

      card = service.review(card, fsrs.Rating.again, at: now.add(const Duration(days: 20)));
      expect(card.state, fsrs.State.relearning);
    });
  });

  group('FsrsService — fase de aprendizaje con pasos fijos', () {
    final t0 = DateTime.utc(2026, 1, 1, 12);

    test('tarjeta nueva: Otra vez 1 min, Difícil 10 min, Bien 15 min, Fácil 3 días', () {
      final preview = service.previewDueDates(newCard(), at: t0);

      expect(preview[fsrs.Rating.again]!.difference(t0), const Duration(minutes: 1));
      expect(preview[fsrs.Rating.hard]!.difference(t0), const Duration(minutes: 10));
      expect(preview[fsrs.Rating.good]!.difference(t0), const Duration(minutes: 15));
      expect(preview[fsrs.Rating.easy]!.difference(t0), const Duration(days: 3));
    });

    test('primer Bien: 15 min y sigue aprendiendo; segundo Bien: 1 día y se gradúa', () {
      final first = service.review(newCard(), fsrs.Rating.good, at: t0);
      expect(first.state, fsrs.State.learning);
      expect(first.due.difference(t0), const Duration(minutes: 15));

      final t1 = t0.add(const Duration(minutes: 15));
      final second = service.review(first, fsrs.Rating.good, at: t1);
      expect(second.state, fsrs.State.review);
      expect(second.due.difference(t1), const Duration(days: 1));
    });

    test('Fácil gradúa de inmediato; Otra vez y Difícil dejan la tarjeta aprendiendo', () {
      expect(service.review(newCard(), fsrs.Rating.again, at: t0).state, fsrs.State.learning);
      expect(service.review(newCard(), fsrs.Rating.hard, at: t0).state, fsrs.State.learning);
      expect(service.review(newCard(), fsrs.Rating.easy, at: t0).state, fsrs.State.review);
    });

    test('segunda repetición con "Otra vez": vuelve a 15 min y luego Bien pasa a 1 día', () {
      final first = service.review(newCard(), fsrs.Rating.good, at: t0);
      final t1 = t0.add(const Duration(minutes: 15));
      final again = service.review(first, fsrs.Rating.again, at: t1);
      expect(again.state, fsrs.State.learning);
      expect(again.due.difference(t1), const Duration(minutes: 15));

      final t2 = t1.add(const Duration(minutes: 15));
      final good = service.review(again, fsrs.Rating.good, at: t2);
      expect(good.state, fsrs.State.review);
      expect(good.due.difference(t2), const Duration(days: 1));
    });

    test('Otra vez en la primera repetición sigue siendo 1 min y Bien después da 15 min', () {
      final again = service.review(newCard(), fsrs.Rating.again, at: t0);
      expect(again.due.difference(t0), const Duration(minutes: 1));
      final t1 = t0.add(const Duration(minutes: 2));
      final good = service.review(again, fsrs.Rating.good, at: t1);
      expect(good.state, fsrs.State.learning);
      expect(good.due.difference(t1), const Duration(minutes: 15));
    });

    test('ya graduada, el intervalo lo decide FSRS (no el paso fijo de 1 día)', () {
      var card = service.review(newCard(), fsrs.Rating.good, at: t0);
      card = service.review(card, fsrs.Rating.good, at: t0.add(const Duration(minutes: 15)));
      final t1 = t0.add(const Duration(days: 1, minutes: 15));
      final third = service.review(card, fsrs.Rating.good, at: t1);

      expect(third.state, fsrs.State.review);
      expect(third.due.difference(t1) > const Duration(days: 1), isTrue);
    });

    test('fallar una tarjeta en Review la manda a Relearning con 15 min y luego Bien a 1 día', () {
      var card = service.review(newCard(), fsrs.Rating.good, at: t0);
      card = service.review(card, fsrs.Rating.good, at: t0.add(const Duration(minutes: 15)));
      expect(card.state, fsrs.State.review);

      final tFail = t0.add(const Duration(days: 10));
      final lapsed = service.review(card, fsrs.Rating.again, at: tFail);
      expect(lapsed.state, fsrs.State.relearning);
      expect(lapsed.due.difference(tFail), const Duration(minutes: 15));

      final tBack = tFail.add(const Duration(minutes: 15));
      final back = service.review(lapsed, fsrs.Rating.good, at: tBack);
      expect(back.state, fsrs.State.review);
      expect(back.due.difference(tBack), const Duration(days: 1));
    });
  });

  group('FsrsService.retrievability', () {
    test('una tarjeta nunca repasada tiene retrievability 0 (no se puede medir aún)', () {
      expect(service.retrievability(newCard()), 0);
    });

    test('la retrievability siempre está entre 0 y 1', () {
      final now = DateTime.now();
      final card = service.review(newCard(), fsrs.Rating.good, at: now);
      final r = service.retrievability(card, at: now.add(const Duration(days: 3)));
      expect(r, greaterThanOrEqualTo(0));
      expect(r, lessThanOrEqualTo(1));
    });

    test('mientras más pasa el tiempo sin repasar, más baja la retrievability', () {
      final now = DateTime.now();
      final card = service.review(newCard(), fsrs.Rating.good, at: now);
      final soon = service.retrievability(card, at: now.add(const Duration(days: 1)));
      final later = service.retrievability(card, at: now.add(const Duration(days: 10)));
      expect(later, lessThan(soon));
    });
  });

  group('FsrsService.previewDueDates', () {
    test('no modifica la tarjeta original (es solo una vista previa)', () {
      final now = DateTime.now();
      final card = newCard();
      service.previewDueDates(card, at: now);

      expect(card.lastReview, isNull);
      expect(card.state, fsrs.State.learning);
    });

    test('da una fecha distinta por cada una de las 4 calificaciones', () {
      final now = DateTime.now();
      final preview = service.previewDueDates(newCard(), at: now);

      expect(preview.keys.toSet(), fsrs.Rating.values.toSet());
      expect(
        preview[fsrs.Rating.again]!.isBefore(preview[fsrs.Rating.easy]!) ||
            preview[fsrs.Rating.again]!.isAtSameMomentAs(preview[fsrs.Rating.easy]!),
        isTrue,
      );
    });
  });
}
