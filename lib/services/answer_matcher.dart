import '../models/exercise.dart';

/// Comparación tolerante de respuestas escritas.
///
/// Regla: una respuesta es válida si, tras normalizar (minúsculas, sin
/// puntuación) y expandir contracciones, coincide con alguna de las
/// respuestas aceptadas. Así "I'm happy" y "I am happy" cuentan igual, y
/// "can't" = "cannot" = "can not".
class AnswerMatcher {
  AnswerMatcher._();

  static const Map<String, String> _contractions = {
    "i'm": 'i am',
    "you're": 'you are',
    "we're": 'we are',
    "they're": 'they are',
    "he's": 'he is',
    "she's": 'she is',
    "it's": 'it is',
    "that's": 'that is',
    "there's": 'there is',
    "what's": 'what is',
    "i've": 'i have',
    "you've": 'you have',
    "we've": 'we have',
    "they've": 'they have',
    "i'll": 'i will',
    "you'll": 'you will',
    "he'll": 'he will',
    "she'll": 'she will',
    "we'll": 'we will',
    "they'll": 'they will',
    "i'd": 'i would',
    "you'd": 'you would',
    "don't": 'do not',
    "doesn't": 'does not',
    "didn't": 'did not',
    "isn't": 'is not',
    "aren't": 'are not',
    "wasn't": 'was not',
    "weren't": 'were not',
    "haven't": 'have not',
    "hasn't": 'has not',
    "won't": 'will not',
    "wouldn't": 'would not',
    "couldn't": 'could not',
    "shouldn't": 'should not',
    "can't": 'can not',
    'cannot': 'can not',
    "let's": 'let us',
  };

  /// Forma canónica de una respuesta (para comparar).
  static String canonical(String s) {
    final words = Exercise.normalize(s).split(' ');
    return words.map((w) => _contractions[w] ?? w).join(' ').trim();
  }

  /// ¿[given] coincide con alguna de las respuestas [accepted]?
  static bool matches(String given, Iterable<String> accepted) {
    final g = canonical(given);
    if (g.isEmpty) return false;
    return accepted.any((a) => canonical(a) == g);
  }
}
