import 'package:flutter_test/flutter_test.dart';

import 'package:daily_english/models/exercise.dart';

void main() {
  group('Exercise.checkText', () {
    const e = Exercise(
      id: 'x',
      prompt: 'Escribe en inglés: "gracias"',
      type: ExerciseType.typing,
      answer: 'thank you|thanks',
    );

    test('ignora mayúsculas, puntuación y espacios', () {
      expect(e.checkText('Thank you!'), isTrue);
      expect(e.checkText('  THANKS  '), isTrue);
      expect(e.checkText('thank   you'), isTrue);
    });

    test('rechaza respuestas incorrectas o vacías', () {
      expect(e.checkText('thank'), isFalse);
      expect(e.checkText(''), isFalse);
    });
  });

  group('Exercise.checkOrder', () {
    const e = Exercise(
      id: 'y',
      prompt: 'Ordena la frase',
      type: ExerciseType.order,
      tokens: ['I', 'eat', 'bread.'],
    );

    test('acepta solo el orden exacto', () {
      expect(e.checkOrder(['I', 'eat', 'bread.']), isTrue);
      expect(e.checkOrder(['eat', 'I', 'bread.']), isFalse);
      expect(e.checkOrder(['I', 'eat']), isFalse);
    });
  });

  group('Exercise de selección múltiple', () {
    test('isCorrect compara con correctIndex', () {
      const e = Exercise(id: 'z', prompt: 'p', options: ['a', 'b'], correctIndex: 1);
      expect(e.isCorrect(1), isTrue);
      expect(e.isCorrect(0), isFalse);
    });
  });
}
