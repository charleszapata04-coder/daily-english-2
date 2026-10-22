/// Actividades de producción (el alumno escribe inglés).
/// kind: translate (ES→EN), complete (completar con ___), open (respuesta
/// abierta: se revisa por criterios básicos, no es corrección completa).
class ProductionPrompt {
  final String id;
  final String level; // A1, A2, B1 (orientativo)
  final String kind;
  final String prompt; // enunciado en español
  final String? sentence; // para complete: frase con ___
  final List<String> answers; // respuestas aceptadas (translate/complete)
  final List<List<String>> keywords; // open: cada grupo = alternativas
  final int minWords; // open
  final String model; // modelo que se muestra DESPUÉS de intentar
  const ProductionPrompt({
    required this.id,
    required this.level,
    required this.kind,
    required this.prompt,
    this.sentence,
    this.answers = const [],
    this.keywords = const [],
    this.minWords = 0,
    required this.model,
  });
}

class ProductionPrompts {
  ProductionPrompts._();

  static const List<ProductionPrompt> all = [
    // ---- A1: traducir
    ProductionPrompt(id: 'pr1', level: 'A1', kind: 'translate', prompt: 'Traduce: "Me llamo Ana."', answers: ["My name is Ana", "I am Ana", "I'm Ana"], model: "My name is Ana."),
    ProductionPrompt(id: 'pr2', level: 'A1', kind: 'translate', prompt: 'Traduce: "Tengo dos hermanos."', answers: ["I have two brothers", "I have 2 brothers"], model: "I have two brothers."),
    ProductionPrompt(id: 'pr3', level: 'A1', kind: 'translate', prompt: 'Traduce: "Ella es mi madre."', answers: ["She is my mother", "She's my mother"], model: "She is my mother."),
    ProductionPrompt(id: 'pr4', level: 'A1', kind: 'translate', prompt: 'Traduce: "¿Dónde está el baño?"', answers: ["Where is the bathroom", "Where's the bathroom", "Where is the restroom", "Where is the toilet"], model: "Where is the bathroom?"),
    ProductionPrompt(id: 'pr5', level: 'A1', kind: 'translate', prompt: 'Traduce: "Quiero un café, por favor."', answers: ["I want a coffee, please", "I want a coffee please", "A coffee, please", "I would like a coffee, please", "I'd like a coffee, please"], model: "I would like a coffee, please."),
    // ---- A1: completar
    ProductionPrompt(id: 'pr6', level: 'A1', kind: 'complete', prompt: 'Completa con la forma correcta de "to be".', sentence: "They ___ students.", answers: ["are"], model: "They are students."),
    ProductionPrompt(id: 'pr7', level: 'A1', kind: 'complete', prompt: 'Completa con el verbo correcto.', sentence: "She ___ to school every day. (go)", answers: ["goes"], model: "She goes to school every day."),
    // ---- A2: traducir
    ProductionPrompt(id: 'pr8', level: 'A2', kind: 'translate', prompt: 'Traduce: "Ayer fui al mercado."', answers: ["Yesterday I went to the market", "I went to the market yesterday"], model: "Yesterday I went to the market."),
    ProductionPrompt(id: 'pr9', level: 'A2', kind: 'translate', prompt: 'Traduce: "Mañana voy a visitar a mi abuela."', answers: ["Tomorrow I am going to visit my grandmother", "I am going to visit my grandmother tomorrow", "Tomorrow I'm going to visit my grandmother", "Tomorrow I am going to visit my grandma", "I'm going to visit my grandmother tomorrow", "I'm going to visit my grandma tomorrow"], model: "Tomorrow I'm going to visit my grandmother."),
    ProductionPrompt(id: 'pr10', level: 'A2', kind: 'translate', prompt: 'Traduce: "No tengo tiempo hoy."', answers: ["I don't have time today", "I do not have time today", "I have no time today"], model: "I don't have time today."),
    ProductionPrompt(id: 'pr11', level: 'A2', kind: 'translate', prompt: 'Traduce: "¿Puedes ayudarme, por favor?"', answers: ["Can you help me, please", "Can you help me please", "Could you help me, please", "Could you help me please"], model: "Can you help me, please?"),
    ProductionPrompt(id: 'pr12', level: 'A2', kind: 'complete', prompt: 'Completa con el pasado del verbo.', sentence: "Last night we ___ a good film. (watch)", answers: ["watched"], model: "Last night we watched a good film."),
    ProductionPrompt(id: 'pr13', level: 'A2', kind: 'complete', prompt: 'Completa con la palabra correcta.', sentence: "My brother is taller ___ me.", answers: ["than"], model: "My brother is taller than me."),
    // ---- B1
    ProductionPrompt(id: 'pr14', level: 'B1', kind: 'translate', prompt: 'Traduce: "Si tuviera más tiempo, viajaría más."', answers: ["If I had more time, I would travel more", "If I had more time I would travel more", "If I had more time, I'd travel more", "I would travel more if I had more time", "I'd travel more if I had more time"], model: "If I had more time, I would travel more."),
    ProductionPrompt(id: 'pr15', level: 'B1', kind: 'translate', prompt: 'Traduce: "Llevo dos años aprendiendo inglés."', answers: ["I have been learning English for two years", "I've been learning English for two years", "I have been studying English for two years", "I've been studying English for two years"], model: "I've been learning English for two years."),
    ProductionPrompt(id: 'pr16', level: 'B1', kind: 'complete', prompt: 'Completa con la forma correcta.', sentence: "I have ___ to Mexico twice. (be)", answers: ["been"], model: "I have been to Mexico twice."),
    // ---- Abiertas
    ProductionPrompt(id: 'pr17', level: 'A1', kind: 'open', prompt: 'Preséntate en inglés: di tu nombre, de dónde eres y qué haces.', keywords: [["my name", "i am", "i'm"], ["from", "live"], ["work", "study", "student", "teacher", "job"]], minWords: 8, model: "Hi, my name is Daniel. I'm from Venezuela. I work in a shop and I study English."),
    ProductionPrompt(id: 'pr18', level: 'A1', kind: 'open', prompt: 'Describe tu desayuno de hoy (mínimo 2 frases).', keywords: [["breakfast", "eat", "have", "drink"]], minWords: 6, model: "I had bread and coffee for breakfast. I also ate an apple."),
    ProductionPrompt(id: 'pr19', level: 'A2', kind: 'open', prompt: 'Escribe un mensaje a un amigo para invitarlo a cenar el sábado.', keywords: [["saturday"], ["dinner", "eat", "cook"], ["can", "would", "want", "come", "invite"]], minWords: 10, model: "Hi Tom! Would you like to come to my house for dinner on Saturday? I'm going to cook pasta. Let me know!"),
    ProductionPrompt(id: 'pr20', level: 'A2', kind: 'open', prompt: 'Cuenta qué hiciste el fin de semana pasado (mínimo 3 frases).', keywords: [["went", "was", "had", "saw", "met", "played", "visited", "watched", "cooked", "stayed"]], minWords: 12, model: "Last weekend I visited my parents. We cooked lunch together and watched a film. On Sunday I stayed at home."),
    ProductionPrompt(id: 'pr21', level: 'A2', kind: 'open', prompt: 'Escribe un correo corto para pedir información sobre un curso de inglés.', keywords: [["course", "class"], ["information", "price", "schedule", "cost", "start"], ["please", "thank", "would", "could"]], minWords: 15, model: "Hello, I would like some information about your English course. Could you tell me the price and the schedule? Thank you."),
    ProductionPrompt(id: 'pr22', level: 'B1', kind: 'open', prompt: 'Da tu opinión: ¿es mejor vivir en una ciudad grande o en un pueblo? Explica por qué.', keywords: [["city", "town", "village"], ["because", "since"], ["think", "believe", "opinion", "prefer"]], minWords: 20, model: "I think living in a small town is better because life is quieter and cheaper. However, a big city has more jobs, so it depends on what you need."),
    ProductionPrompt(id: 'pr23', level: 'B1', kind: 'open', prompt: 'Escribe un mensaje para quejarte de un producto que llegó dañado y pide una solución.', keywords: [["damaged", "broken", "problem"], ["refund", "replace", "replacement", "solution", "exchange"], ["please", "could", "would"]], minWords: 20, model: "Hello, I received my order yesterday, but the product was damaged. Could you please send me a replacement or give me a refund? Thank you."),
  ];
}
