import 'package:flutter_test/flutter_test.dart';

import 'package:daily_english/services/feedback_service.dart';

void main() {
  group('FeedbackService.check', () {
    test('una respuesta válida alternativa cuenta como correcta', () {
      final r = FeedbackService.check("I'm Ana", ['My name is Ana', 'I am Ana']);
      expect(r.correct, isTrue);
      expect(r.type, isNull);
    });

    test('1–2 letras de diferencia = ortografía', () {
      final r = FeedbackService.check('I like banan', ['I like banana']);
      expect(r.correct, isFalse);
      expect(r.type, ErrorType.spelling);
      expect(r.message, contains('ortografía'));
    });

    test('falta una palabra pequeña = gramática', () {
      final r = FeedbackService.check('She going to school', ['She is going to school']);
      expect(r.correct, isFalse);
      expect(r.type, ErrorType.grammar);
    });

    test('otra palabra distinta = vocabulario', () {
      final r = FeedbackService.check('I eat water', ['I drink water']);
      expect(r.correct, isFalse);
      expect(r.type, ErrorType.vocabulary);
    });

    test('respuesta vacía = comprensión', () {
      final r = FeedbackService.check('  ', ['Hello']);
      expect(r.correct, isFalse);
      expect(r.type, ErrorType.comprehension);
    });

    test('muestra la primera respuesta aceptada como corrección', () {
      final r = FeedbackService.check('xyz', ['Hello', 'Hi']);
      expect(r.corrected, 'Hello');
    });

    test('levenshtein básico', () {
      expect(FeedbackService.levenshtein('kitten', 'sitting'), 3);
      expect(FeedbackService.levenshtein('', 'abc'), 3);
      expect(FeedbackService.levenshtein('same', 'same'), 0);
    });
  });
}
