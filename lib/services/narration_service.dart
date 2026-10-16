import 'speech_service.dart';

/// Un tramo de texto con su idioma ("es" o "en").
class NarrationSegment {
  final String lang;
  final String text;
  const NarrationSegment(this.lang, this.text);
}

/// Parte un texto de clase (español con trozos en inglés) en tramos para
/// que la voz lea cada idioma con su acento. Es heurístico: cuenta
/// palabras funcionales de cada idioma y usa las palabras de la clase
/// como pista. Las comillas y los separadores (":", "=", "—", "→") abren
/// un tramo nuevo.
class Narration {
  Narration._();

  static const Set<String> _en = {'about','after','again','also','always','am','an','and','any','are','arent','ask','asked','at','be','because','been','before','being','but','by','can','cant','come','could','did','didnt','do','does','doesnt','dont','for','from','get','give','go','going','had','has','have','he','hello','her','here','hes','hi','him','his','how','i','id','if','ill','im','in','is','isnt','it','ive','just','know','let','lets','like','look','make','many','much','my','need','never','not','now','of','often','on','or','our','please','put','said','see','she','shes','should','so','some','sometimes','take','tell','than','thank','thanks','that','the','their','them','then','there','these','they','theyre','think','this','those','to','today','told','tomorrow','too','us','usually','very','want','was','wasnt','we','were','werent','what','when','where','which','while','who','whom','whose','will','with','wont','would','yes','yesterday','you','your','youre'};
  static const Set<String> _es = {'ahora','al','allí','antes','aprende','aquí','así','cada','como','con','cuando','cuidado','cuál','cuáles','cómo','de','decir','del','desde','después','dice','dicen','donde','ejemplo','el','en','entre','es','esa','escucha','ese','eso','esta','estar','este','esto','está','están','forma','formas','frase','frases','futuro','fíjate','hace','hacer','hasta','hay','importante','la','las','lee','letra','letras','lo','los','lugar','me','mi','mientras','muy','más','nombre','nombres','nunca','ojo','oraciones','oración','otra','otras','otro','otros','palabra','palabras','para','pasado','pero','por','porque','practica','presente','puede','pueden','que','qué','recuerda','regla','se','ser','si','siempre','significa','sin','sobre','solo','son','sonido','sonidos','su','sus','sólo','también','te','tiempo','tiempos','tiene','tienen','toda','todas','todo','todos','tu','un','una','unas','unos','usa','usan','usar','verbo','verbos','y','ya'};

  static final RegExp _tok = RegExp(r"[a-záéíóúñü']+");
  static final RegExp _acc = RegExp(r'[áéíóúñü]');
  static final RegExp _quote = RegExp(r'([«"“][^»"”]{1,80}[»"”])');
  static final RegExp _split =
      RegExp(r'(?<=[.!?:;])\s+|\s+[—–=→/]\s+|\s+·\s+|\n+');
  static final RegExp _ipa = RegExp(r'/[^/\n]{1,40}/');
  static final RegExp _hasText = RegExp(r'[a-záéíóúñü0-9]', caseSensitive: false);

  /// Palabras (en minúscula) de los términos nuevos de la clase.
  static Set<String> lessonWords(Iterable<String> headwords) => {
        for (final h in headwords)
          ...h.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty),
      };

  static String? _classify(String p, Set<String> lw) {
    final toks = _tok.allMatches(p.toLowerCase()).map((m) => m.group(0)!).toList();
    if (toks.isEmpty) return null;
    var en = 0, es = 0, lh = 0;
    for (final w in toks) {
      final k = w.replaceAll("'", '');
      if (w.contains("'")) en++;
      if (_en.contains(k)) en++;
      if (_es.contains(w)) es++;
      if (_acc.hasMatch(w)) es += 2;
      if (lw.contains(w)) lh++;
    }
    if (p.contains('¿') || p.contains('¡')) es += 2;
    if (en > es) return 'en';
    if (es > en) return 'es';
    if (en == 0 && es == 0) {
      if (toks.every((w) => w.length <= 1)) return 'en';
      return lh > 0 ? 'en' : 'es';
    }
    return lh > 0 ? 'en' : 'es';
  }

  /// Segmenta `text`. `lw` = palabras de la clase (ver [lessonWords]).
  static List<NarrationSegment> segment(String text, Set<String> lw) {
    final raw = text.replaceAll(_ipa, ' ').replaceAll('*', '');
    final out = <NarrationSegment>[];
    void add(String lang, String t) {
      if (out.isNotEmpty && out.last.lang == lang) {
        out[out.length - 1] = NarrationSegment(lang, '${out.last.text} $t');
      } else {
        out.add(NarrationSegment(lang, t));
      }
    }

    for (final chunk in raw.split(_quote)) {
      var c = chunk;
      if (c.trim().isEmpty) continue;
      c = c.replaceAll(RegExp(r'[«»"“”]'), '');
      for (var p in c.split(_split)) {
        p = p.trim();
        if (p.isEmpty || !_hasText.hasMatch(p)) continue;
        final l = _classify(p, lw);
        if (l != null) add(l, p);
      }
    }
    return out;
  }

  /// Reproduce los tramos uno tras otro con la voz de cada idioma.
  static Future<void> play(List<NarrationSegment> segs, {VoidCallback0? onDone}) =>
      SpeechService.instance.speakSegments(
        [for (final s in segs) (s.lang, s.text)],
        onDone: onDone,
      );

  static Future<void> stop() => SpeechService.instance.stop();
}

typedef VoidCallback0 = void Function();
