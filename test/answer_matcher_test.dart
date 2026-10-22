import 'package:flutter_test/flutter_test.dart';

import 'package:daily_english/services/answer_matcher.dart';

void main() {
  group('AnswerMatcher', () {
    test('acepta contracciones y su forma completa', () {
      expect(AnswerMatcher.matches("I'm happy", ['I am happy']), isTrue);
      expect(AnswerMatcher.matches('I am happy', ["I'm happy"]), isTrue);
      expect(AnswerMatcher.matches("She doesn't know", ['She does not know']), isTrue);
    });

    test('can\'t, cannot y can not son equivalentes', () {
      expect(AnswerMatcher.matches("I can't go", ['I cannot go']), isTrue);
      expect(AnswerMatcher.matches('I can not go', ["I can't go"]), isTrue);
    });

    test('ignora mayúsculas, puntuación y espacios', () {
      expect(AnswerMatcher.matches('  THANK   you!! ', ['Thank you']), isTrue);
    });

    test('rechaza respuestas distintas o vacías', () {
      expect(AnswerMatcher.matches('thank', ['Thank you']), isFalse);
      expect(AnswerMatcher.matches('   ', ['Thank you']), isFalse);
    });

    test('acepta cualquiera de varias respuestas válidas', () {
      expect(AnswerMatcher.matches('Hi', ['Hello', 'Hi']), isTrue);
    });
  });
}
