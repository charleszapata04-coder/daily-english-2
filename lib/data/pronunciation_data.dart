/// Contenido de pronunciación (solo escucha de modelos; la app NO graba
/// ni puntúa la voz del alumno).
class MinimalPair {
  final String a;
  final String b;
  final String tip; // diferencia explicada en español
  const MinimalPair(this.a, this.b, this.tip);
}

class StressWord {
  final String word;
  final List<String> syllables;
  final int stressed; // índice de la sílaba acentuada
  const StressWord(this.word, this.syllables, this.stressed);
}

class RhythmSentence {
  final String text;
  final String tip;
  const RhythmSentence(this.text, this.tip);
}

class PronunciationData {
  PronunciationData._();

  static const List<MinimalPair> pairs = [
    MinimalPair('ship', 'sheep', 'ship: vocal corta /ɪ/; sheep: vocal larga /iː/.'),
    MinimalPair('bit', 'beat', 'bit: /ɪ/ corta; beat: /iː/ larga.'),
    MinimalPair('full', 'fool', 'full: /ʊ/ corta; fool: /uː/ larga.'),
    MinimalPair('live', 'leave', 'live: /ɪ/ corta; leave: /iː/ larga.'),
    MinimalPair('bad', 'bed', 'bad: /æ/ más abierta; bed: /e/ como en español.'),
    MinimalPair('cat', 'cut', 'cat: /æ/; cut: /ʌ/ (vocal corta y relajada).'),
    MinimalPair('think', 'sink', 'think empieza con /θ/ (lengua entre los dientes); sink con /s/.'),
    MinimalPair('three', 'tree', 'three: /θ/; tree: /t/.'),
    MinimalPair('very', 'berry', 'very empieza con /v/ (dientes y labio); berry con /b/.'),
    MinimalPair('light', 'right', 'light: /l/; right: /r/ (la lengua no toca el paladar).'),
    MinimalPair('chair', 'share', 'chair empieza con /tʃ/; share con /ʃ/.'),
    MinimalPair('wine', 'vine', 'wine: /w/ (labios redondeados); vine: /v/.'),
  ];

  static const List<StressWord> stress = [
    StressWord('banana', ['ba', 'na', 'na'], 1),
    StressWord('hotel', ['ho', 'tel'], 1),
    StressWord('teacher', ['tea', 'cher'], 0),
    StressWord('begin', ['be', 'gin'], 1),
    StressWord('police', ['po', 'lice'], 1),
    StressWord('table', ['ta', 'ble'], 0),
    StressWord('computer', ['com', 'pu', 'ter'], 1),
    StressWord('beautiful', ['beau', 'ti', 'ful'], 0),
    StressWord('together', ['to', 'ge', 'ther'], 1),
    StressWord('important', ['im', 'por', 'tant'], 1),
    StressWord('information', ['in', 'for', 'ma', 'tion'], 2),
    StressWord('photograph', ['pho', 'to', 'graph'], 0),
  ];

  static const List<RhythmSentence> rhythm = [
    RhythmSentence("I want a cup of coffee.", 'Se acentúan want, cup y coffee; "a" y "of" suenan muy débiles.'),
    RhythmSentence("She is going to the market.", 'Acentúa going y market; "to the" se dice rápido.'),
    RhythmSentence("Where do you work?", 'En preguntas con Wh-, la voz baja al final.'),
    RhythmSentence("Do you like pizza?", 'En preguntas de sí o no, la voz sube al final.'),
    RhythmSentence("I can swim, but I can't dance.", 'can suena débil; can\'t se acentúa más.'),
    RhythmSentence("He lives in London and works in Paris.", 'Acentúa las palabras con contenido: lives, London, works, Paris.'),
    RhythmSentence("It's a beautiful day, isn't it?", 'En la pregunta final ("isn\'t it?") la voz suele subir.'),
    RhythmSentence("Could you open the window, please?", 'Para ser cortés, suaviza el tono y sube un poco al final.'),
  ];
}
