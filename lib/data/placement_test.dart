/// Preguntas del test de nivel (5 por nivel). Archivo GENERADO.
class PlacementQuestion {
  final String level;
  final String prompt;
  final List<String> options;
  final int correct;
  const PlacementQuestion(this.level, this.prompt, this.options, this.correct);
}

class PlacementTest {
  PlacementTest._();

  static const List<String> levels = ['A0', 'A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  /// Primera clase de cada nivel (a dónde saltar según el resultado).
  static const Map<String, String> startLesson = {'A0': 'l_c1', 'A1': 'l_c11', 'A2': 'l_c55', 'B1': 'l_c95', 'B2': 'l_c145', 'C1': 'l_c265', 'C2': 'l_c361'};

  static const List<PlacementQuestion> questions = [
    PlacementQuestion('A0', '¿Qué significa "apple"?', ['manzana', 'casa', 'perro', 'libro'], 0),
    PlacementQuestion('A0', 'Completa: "My name ___ Ana."', ['am', 'is', 'are', 'be'], 1),
    PlacementQuestion('A0', '¿Cómo se dice "gracias"?', ['please', 'sorry', 'thanks', 'hello'], 2),
    PlacementQuestion('A0', 'Completa: "I ___ a student."', ['is', 'are', 'am', 'be'], 2),
    PlacementQuestion('A0', '¿Qué significa "good morning"?', ['buenas noches', 'buenos días', 'hasta luego', 'de nada'], 1),
    PlacementQuestion('A1', 'Completa: "She ___ to school every day."', ['go', 'goes', 'going', 'gone'], 1),
    PlacementQuestion('A1', 'Completa: "There ___ two books on the table."', ['is', 'are', 'am', 'be'], 1),
    PlacementQuestion('A1', '¿Qué significa "I don\'t like coffee"?', ['No me gusta el café', 'Me gusta el café', 'No tengo café', 'Quiero café'], 0),
    PlacementQuestion('A1', 'Completa: "We ___ pizza now."', ['eat', 'eats', 'are eating', 'ate'], 2),
    PlacementQuestion('A1', 'Elige la frase correcta:', ['He have a dog.', 'He has a dog.', 'He haves a dog.', 'He is a dog has.'], 1),
    PlacementQuestion('A2', 'Completa: "Yesterday I ___ to the market."', ['go', 'goes', 'went', 'gone'], 2),
    PlacementQuestion('A2', 'Completa: "This bag is ___ than that one."', ['heavy', 'heavier', 'more heavy', 'heaviest'], 1),
    PlacementQuestion('A2', 'Completa: "Tomorrow we ___ visit my aunt."', ['are going to', 'did', 'were', 'has'], 0),
    PlacementQuestion('A2', 'Completa: "You ___ wear a helmet. It is the rule."', ['must', 'might', 'would', 'did'], 0),
    PlacementQuestion('A2', 'Completa: "I have lived here ___ 2020."', ['for', 'since', 'ago', 'during'], 1),
    PlacementQuestion('B1', 'Completa: "If I ___ rich, I would travel the world."', ['am', 'was', 'were', 'will be'], 2),
    PlacementQuestion('B1', 'Completa: "The window ___ by the wind last night."', ['broke', 'was broken', 'has broke', 'breaks'], 1),
    PlacementQuestion('B1', '"He said, \'I am tired.\'" → He said that he ___ tired.', ['is', 'was', 'has been', 'will be'], 1),
    PlacementQuestion('B1', 'Completa: "I ___ in this city for ten years."', ['live', 'lived', 'have lived', 'am living'], 2),
    PlacementQuestion('B1', 'Completa: "The man ___ lives next door is a doctor."', ['who', 'which', 'whose', 'where'], 0),
    PlacementQuestion('B2', 'Completa: "If I had saved more, I ___ rich now."', ['would be', 'will be', 'would have been', 'am'], 0),
    PlacementQuestion('B2', 'Completa: "He denied ___ the money."', ['to take', 'taking', 'take', 'took'], 1),
    PlacementQuestion('B2', 'Completa: "I wish I ___ more time to study."', ['have', 'had', 'would have', 'will have'], 1),
    PlacementQuestion('B2', 'Completa: "She looks upset. She must ___ the news already."', ['hear', 'heard', 'have heard', 'be hearing'], 2),
    PlacementQuestion('B2', 'Completa: "Hardly ___ arrived when it started to rain."', ['we had', 'had we', 'did we', 'we have'], 1),
    PlacementQuestion('C1', 'Completa: "Not only ___ the exam, but she also got the top score."', ['she passed', 'did she pass', 'she did pass', 'passed she'], 1),
    PlacementQuestion('C1', 'Completa: "It is essential that every student ___ the form."', ['submits', 'submit', 'submitted', 'will submit'], 1),
    PlacementQuestion('C1', 'Completa: "___ you need help, just call me."', ['Should', 'Would', 'Were', 'Had'], 0),
    PlacementQuestion('C1', '¿Qué significa "The deal fell through"?', ['El trato se canceló', 'El trato se firmó', 'El trato mejoró', 'El trato se retrasó'], 0),
    PlacementQuestion('C1', 'Completa: "He is said ___ very generous."', ['being', 'to be', 'be', 'that is'], 1),
    PlacementQuestion('C2', 'Completa: "Were it not for your help, I ___ failed."', ['would have', 'will have', 'had', 'would'], 0),
    PlacementQuestion('C2', '¿Qué significa "to bite the bullet"?', ['Aguantar y afrontar algo difícil', 'Comer demasiado rápido', 'Disparar un arma', 'Rendirse'], 0),
    PlacementQuestion('C2', 'Completa: "Little ___ he know that the door was open."', ['did', 'does', 'has', 'was'], 0),
    PlacementQuestion('C2', '¿Cuál es el significado de "ubiquitous"?', ['Presente en todas partes', 'Muy escaso', 'Peligroso', 'Antiguo'], 0),
    PlacementQuestion('C2', 'Completa: "The report, ___ findings surprised everyone, was published."', ['whose', 'which', 'who', 'that'], 0),
  ];

  /// Un nivel se "supera" con 3 aciertos de 5. El nivel recomendado es el
  /// primero que NO se supera (se empieza ahí); si se superan todos, C2.
  static String recommendedLevel(List<int?> answers) {
    for (final level in levels) {
      var ok = 0;
      for (var i = 0; i < questions.length; i++) {
        if (questions[i].level == level && answers[i] == questions[i].correct) ok++;
      }
      if (ok < 3) return level;
    }
    return 'C2';
  }
}
