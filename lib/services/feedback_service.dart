import '../models/exercise.dart';
import 'answer_matcher.dart';

/// Tipos de error que la app distingue (reglas simples, ver [classify]).
enum ErrorType { spelling, grammar, vocabulary, comprehension, unclassified }

extension ErrorTypeLabel on ErrorType {
  String get label => switch (this) {
        ErrorType.spelling => 'Ortografía',
        ErrorType.grammar => 'Gramática',
        ErrorType.vocabulary => 'Vocabulario',
        ErrorType.comprehension => 'Comprensión',
        ErrorType.unclassified => 'Sin clasificar',
      };
}

/// Resultado de corregir una respuesta escrita.
class FeedbackResult {
  final bool correct;
  final ErrorType? type;
  final String message; // explicación sencilla en español
  final String corrected; // respuesta correcta mostrada
  const FeedbackResult({
    required this.correct,
    required this.type,
    required this.message,
    required this.corrected,
  });
}

/// Retroalimentación educativa sin Internet ni IA.
///
/// Reglas (aproximadas, por eso se dice "parece"):
/// 1. Si coincide con una respuesta aceptada (tras expandir contracciones)
///    → correcto.
/// 2. Si está a 1–2 letras de distancia de la respuesta → ortografía.
/// 3. Si las palabras importantes son las mismas y solo faltan, sobran o
///    cambian palabras gramaticales pequeñas (a, the, is, to…) o
///    terminaciones (-s, -ed, -ing) → gramática.
/// 4. En otro caso → vocabulario (otra palabra distinta).
/// Una respuesta vacía se clasifica como comprensión.
class FeedbackService {
  FeedbackService._();

  static const Set<String> _small = {
    'a', 'an', 'the', 'is', 'are', 'am', 'was', 'were', 'do', 'does', 'did',
    'to', 'of', 'in', 'on', 'at', 'for', 'with', 'will', 'would', 'have',
    'has', 'had', 'not', 'be', 'been', 'can', 'could', 'it',
  };

  static int levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        cur[j] = [cur[j - 1] + 1, prev[j] + 1, prev[j - 1] + cost]
            .reduce((x, y) => x < y ? x : y);
      }
      prev = cur;
    }
    return prev[b.length];
  }

  static String _stem(String w) {
    var s = w;
    for (final suf in ['ing', 'ed', 'es', 's']) {
      if (s.length > suf.length + 2 && s.endsWith(suf)) {
        s = s.substring(0, s.length - suf.length);
        break;
      }
    }
    return s;
  }

  /// Corrige [given] frente a las respuestas aceptadas [accepted]
  /// (la primera se muestra como modelo). [explanation] es el texto
  /// del ejercicio, si existe, y se añade como ejemplo adicional.
  static FeedbackResult check(
    String given,
    List<String> accepted, {
    String? explanation,
  }) {
    final model = accepted.isEmpty ? '' : accepted.first;
    if (AnswerMatcher.matches(given, accepted)) {
      return FeedbackResult(
          correct: true, type: null, message: '¡Correcto!', corrected: model);
    }
    final g = AnswerMatcher.canonical(given);
    if (g.isEmpty) {
      return FeedbackResult(
        correct: false,
        type: ErrorType.comprehension,
        message: 'No escribiste nada. Lee otra vez el enunciado y prueba con '
            'lo que recuerdes; no pasa nada por equivocarse.',
        corrected: model,
      );
    }
    // Elegir la respuesta aceptada más cercana.
    String best = AnswerMatcher.canonical(model);
    var bestD = levenshtein(g, best);
    for (final a in accepted) {
      final c = AnswerMatcher.canonical(a);
      final d = levenshtein(g, c);
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    }
    ErrorType type;
    String msg;
    if (bestD <= 2 && best.length > 3) {
      type = ErrorType.spelling;
      msg = 'Casi. Parece un error de ortografía: escribiste "$g" y se '
          'escribe "$best".';
    } else {
      final gw = g.split(' ');
      final bw = best.split(' ');
      final gKey = gw.where((w) => !_small.contains(w)).map(_stem).toList();
      final bKey = bw.where((w) => !_small.contains(w)).map(_stem).toList();
      final sameKey = gKey.length == bKey.length &&
          List.generate(gKey.length, (i) => gKey[i] == bKey[i])
              .every((e) => e);
      if (sameKey && g != best) {
        type = ErrorType.grammar;
        msg = 'Tienes las palabras principales, pero falla la gramática: '
            'una palabra pequeña (a, the, is, to…) o una terminación '
            '(-s, -ed, -ing). Compara con la respuesta correcta.';
      } else {
        type = ErrorType.vocabulary;
        msg = 'Parece que usaste otra palabra distinta. Revisa el '
            'vocabulario de este ejercicio y compáralo con la respuesta.';
      }
    }
    final extra = (explanation == null || explanation.trim().isEmpty)
        ? ''
        : '\n$explanation';
    return FeedbackResult(
      correct: false,
      type: type,
      message: '$msg$extra',
      corrected: model,
    );
  }

  /// Atajo para un [Exercise] de tipo escribir.
  static FeedbackResult checkExercise(Exercise e, String given) => check(
        given,
        (e.answer ?? '').split('|'),
        explanation: e.explanation,
      );
}
