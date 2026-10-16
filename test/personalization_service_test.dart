import 'package:flutter_test/flutter_test.dart';

import 'package:daily_english/models/user_profile.dart';
import 'package:daily_english/services/personalization_service.dart';

void main() {
  group('PersonalizationService.numberToWords', () {
    test('números de un dígito y "teens"', () {
      expect(PersonalizationService.numberToWords(0), 'zero');
      expect(PersonalizationService.numberToWords(7), 'seven');
      expect(PersonalizationService.numberToWords(13), 'thirteen');
      expect(PersonalizationService.numberToWords(19), 'nineteen');
    });

    test('decenas exactas', () {
      expect(PersonalizationService.numberToWords(20), 'twenty');
      expect(PersonalizationService.numberToWords(50), 'fifty');
    });

    test('compuestos usan guion, como pide el encargo (twenty-two)', () {
      expect(PersonalizationService.numberToWords(22), 'twenty-two');
      expect(PersonalizationService.numberToWords(99), 'ninety-nine');
    });

    test('más de 100 sigue siendo texto legible, no un número crudo', () {
      expect(PersonalizationService.numberToWords(100), 'one hundred');
      expect(PersonalizationService.numberToWords(105), 'one hundred five');
    });
  });

  group('PersonalizationService.apply', () {
    const profileWithData = UserProfile(
      name: 'Carlos',
      age: 22,
      level: StartingLevel.scratch,
      dailyGoalId: 'regular',
      onboardingComplete: true,
    );

    const profileEmpty = UserProfile(
      name: '',
      age: null,
      level: StartingLevel.scratch,
      dailyGoalId: 'regular',
      onboardingComplete: false,
    );

    test('sustituye {{userName}} y {{userAgeInWords}} con los datos reales', () {
      final result = PersonalizationService.apply(
        'Hello, {{userName}}! You are {{userAgeInWords}} years old.',
        profileWithData,
      );
      expect(result, 'Hello, Carlos! You are twenty-two years old.');
    });

    test('{{userAge}} sustituye el número crudo', () {
      final result = PersonalizationService.apply('Age: {{userAge}}', profileWithData);
      expect(result, 'Age: 22');
    });

    test('sin variables en la plantilla, el texto no cambia', () {
      const text = 'This sentence has no placeholders.';
      expect(PersonalizationService.apply(text, profileWithData), text);
    });

    test(
      'si el perfil no tiene nombre/edad, usa un ejemplo genérico en vez de bloquear la clase',
      () {
        final result = PersonalizationService.apply(
          'My name is {{userName}}. I\'m {{userAgeInWords}} years old.',
          profileEmpty,
        );
        expect(result, isNot(contains('{{')));
        expect(result, contains('Alex'));
      },
    );

    test('el contenido original de la plantilla no se modifica (sin mutación)', () {
      const template = 'My name is {{userName}}.';
      PersonalizationService.apply(template, profileWithData);
      expect(template, 'My name is {{userName}}.');
    });
  });
}
