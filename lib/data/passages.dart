/// Textos para Lectura y Escucha. Escritos para esta app con vocabulario
/// y estructuras del nivel indicado. El nivel es ORIENTATIVO: lo decidió
/// el autor por el vocabulario y las estructuras usadas, no por una
/// validación CEFR formal.
class PassageQuestion {
  final String question; // en inglés (comprensión)
  final List<String> options;
  final int correct;
  const PassageQuestion(this.question, this.options, this.correct);
}

class Passage {
  final String id;
  final String title;
  final String level; // A1, A2, B1 (orientativo)
  final String kind; // story, dialogue, info, daily
  final String text; // inglés; los párrafos se separan con \n
  final String translation; // español (apoyo opcional)
  final List<PassageQuestion> questions;
  final List<(String, String)> vocab; // (inglés, español)
  const Passage({
    required this.id,
    required this.title,
    required this.level,
    required this.kind,
    required this.text,
    required this.translation,
    required this.questions,
    required this.vocab,
  });
}

class Passages {
  Passages._();

  static String kindLabel(String k) => switch (k) {
        'story' => 'Historia',
        'dialogue' => 'Diálogo',
        'info' => 'Texto informativo',
        _ => 'Vida diaria',
      };

  static const List<Passage> all = [
    Passage(
      id: 'p_a1_morning',
      title: 'My morning',
      level: 'A1',
      kind: 'daily',
      text: "I wake up at seven. I take a shower and I eat breakfast. I have bread and coffee.\nAt eight, I take the bus to work. The bus is always full. I work in a small shop.",
      translation: "Me despierto a las siete. Me ducho y desayuno. Tomo pan y café.\nA las ocho tomo el autobús al trabajo. El autobús siempre está lleno. Trabajo en una tienda pequeña.",
      questions: [
        PassageQuestion("What time does the person wake up?", ["At six", "At seven", "At eight"], 1),
        PassageQuestion("What does the person eat?", ["Bread and coffee", "Rice and tea", "Eggs and milk"], 0),
        PassageQuestion("How does the person go to work?", ["By car", "On foot", "By bus"], 2),
      ],
      vocab: [("wake up", "despertarse"), ("breakfast", "desayuno"), ("shop", "tienda"), ("full", "lleno")],
    ),
    Passage(
      id: 'p_a1_family',
      title: 'My family',
      level: 'A1',
      kind: 'info',
      text: "My name is Ana. I have a small family. My father is a driver and my mother is a nurse.\nI have one brother. His name is Luis. He is ten years old. We have a dog. The dog is brown and very friendly.",
      translation: "Me llamo Ana. Tengo una familia pequeña. Mi padre es conductor y mi madre es enfermera.\nTengo un hermano. Se llama Luis. Tiene diez años. Tenemos un perro. El perro es marrón y muy amistoso.",
      questions: [
        PassageQuestion("What is Ana's mother?", ["A driver", "A nurse", "A teacher"], 1),
        PassageQuestion("How old is Luis?", ["Ten", "Twelve", "Eight"], 0),
        PassageQuestion("What color is the dog?", ["Black", "White", "Brown"], 2),
      ],
      vocab: [("nurse", "enfermera"), ("brother", "hermano"), ("friendly", "amistoso"), ("driver", "conductor")],
    ),
    Passage(
      id: 'p_a1_cafe',
      title: 'At the café',
      level: 'A1',
      kind: 'dialogue',
      text: "Waiter: Good afternoon. What would you like?\nTom: A coffee and a sandwich, please.\nWaiter: Anything else?\nTom: No, thank you. How much is it?\nWaiter: It is six dollars.\nTom: Here you are. Thank you!",
      translation: "Mesero: Buenas tardes. ¿Qué desea?\nTom: Un café y un sándwich, por favor.\nMesero: ¿Algo más?\nTom: No, gracias. ¿Cuánto es?\nMesero: Son seis dólares.\nTom: Aquí tiene. ¡Gracias!",
      questions: [
        PassageQuestion("What does Tom order?", ["Tea and cake", "Coffee and a sandwich", "Juice and soup"], 1),
        PassageQuestion("How much does Tom pay?", ["Five dollars", "Six dollars", "Seven dollars"], 1),
      ],
      vocab: [("would like", "quisiera"), ("anything else", "algo más"), ("how much", "cuánto cuesta"), ("here you are", "aquí tiene")],
    ),
    Passage(
      id: 'p_a1_weather',
      title: 'The weather today',
      level: 'A1',
      kind: 'info',
      text: "Today it is sunny and warm. The sky is blue. It is twenty-five degrees.\nTomorrow it will be cloudy, and on Sunday it will rain. Take an umbrella on Sunday.",
      translation: "Hoy está soleado y cálido. El cielo está azul. Hacen veinticinco grados.\nMañana estará nublado y el domingo lloverá. Lleva un paraguas el domingo.",
      questions: [
        PassageQuestion("What is the weather like today?", ["Sunny and warm", "Cold and windy", "Rainy"], 0),
        PassageQuestion("When will it rain?", ["Tomorrow", "On Sunday", "Today"], 1),
      ],
      vocab: [("sunny", "soleado"), ("cloudy", "nublado"), ("umbrella", "paraguas"), ("degrees", "grados")],
    ),
    Passage(
      id: 'p_a1_shopping',
      title: 'Shopping for shoes',
      level: 'A1',
      kind: 'daily',
      text: "Maria wants new shoes. She goes to a shoe store near her house.\nShe likes a red pair, but they are too small. She tries a bigger size. They fit well. The shoes cost forty dollars, so she buys them.",
      translation: "María quiere zapatos nuevos. Va a una zapatería cerca de su casa.\nLe gustan unos rojos, pero son demasiado pequeños. Prueba una talla más grande. Le quedan bien. Los zapatos cuestan cuarenta dólares, así que los compra.",
      questions: [
        PassageQuestion("Why doesn't Maria buy the first pair?", ["They are too small", "They are too expensive", "They are old"], 0),
        PassageQuestion("How much are the shoes?", ["Thirty dollars", "Forty dollars", "Fifty dollars"], 1),
        PassageQuestion("Where is the shoe store?", ["Near her house", "Near her work", "In another city"], 0),
      ],
      vocab: [("pair", "par"), ("size", "talla"), ("fit", "quedar bien"), ("cost", "costar")],
    ),
    Passage(
      id: 'p_a2_weekend',
      title: 'A weekend trip',
      level: 'A2',
      kind: 'story',
      text: "Last weekend, Carlos and his friends went to the mountains. They left early on Saturday morning and drove for three hours.\nWhen they arrived, they put up their tents near a lake. In the afternoon they walked in the forest and took many photos. At night, they made a fire and cooked dinner together. It was cold, but everybody was happy.",
      translation: "El fin de semana pasado, Carlos y sus amigos fueron a las montañas. Salieron temprano el sábado por la mañana y condujeron durante tres horas.\nCuando llegaron, montaron las tiendas cerca de un lago. Por la tarde caminaron por el bosque y sacaron muchas fotos. Por la noche hicieron una fogata y cocinaron juntos. Hacía frío, pero todos estaban contentos.",
      questions: [
        PassageQuestion("How long was the drive?", ["One hour", "Three hours", "Five hours"], 1),
        PassageQuestion("Where did they put up their tents?", ["In the forest", "Near a lake", "In a village"], 1),
        PassageQuestion("What did they do at night?", ["They went swimming", "They watched a film", "They made a fire and cooked"], 2),
      ],
      vocab: [("tent", "tienda de campaña"), ("lake", "lago"), ("forest", "bosque"), ("fire", "fogata, fuego")],
    ),
    Passage(
      id: 'p_a2_doctor',
      title: 'At the doctor',
      level: 'A2',
      kind: 'dialogue',
      text: "Doctor: What seems to be the problem?\nPatient: I have a headache and a sore throat since Monday.\nDoctor: Do you have a fever?\nPatient: Yes, a little. Last night it was thirty-eight degrees.\nDoctor: You should rest, drink a lot of water and take this medicine twice a day.\nPatient: Thank you, doctor. Should I come back?\nDoctor: Only if you don't feel better in three days.",
      translation: "Doctor: ¿Cuál parece ser el problema?\nPaciente: Tengo dolor de cabeza y dolor de garganta desde el lunes.\nDoctor: ¿Tiene fiebre?\nPaciente: Sí, un poco. Anoche tenía treinta y ocho grados.\nDoctor: Debería descansar, beber mucha agua y tomar esta medicina dos veces al día.\nPaciente: Gracias, doctor. ¿Debo volver?\nDoctor: Solo si no se siente mejor en tres días.",
      questions: [
        PassageQuestion("Since when does the patient feel ill?", ["Since Sunday", "Since Monday", "Since yesterday"], 1),
        PassageQuestion("How often should he take the medicine?", ["Once a day", "Twice a day", "Every hour"], 1),
        PassageQuestion("When should he come back?", ["Tomorrow", "Next week", "If he isn't better in three days"], 2),
      ],
      vocab: [("headache", "dolor de cabeza"), ("sore throat", "dolor de garganta"), ("fever", "fiebre"), ("medicine", "medicina")],
    ),
    Passage(
      id: 'p_a2_city',
      title: 'Living in a big city',
      level: 'A2',
      kind: 'info',
      text: "Many people want to live in big cities because there are more jobs and more things to do. You can go to museums, cinemas and big shops.\nBut big cities have problems too. Houses are expensive, the streets are noisy and there is a lot of traffic. Some people prefer small towns because life is quieter and cheaper.",
      translation: "Mucha gente quiere vivir en grandes ciudades porque hay más trabajos y más cosas que hacer. Se puede ir a museos, cines y grandes tiendas.\nPero las grandes ciudades también tienen problemas. Las casas son caras, las calles son ruidosas y hay mucho tráfico. Algunas personas prefieren los pueblos pequeños porque la vida es más tranquila y barata.",
      questions: [
        PassageQuestion("Why do people want to live in big cities?", ["They are cheaper", "There are more jobs", "They are quieter"], 1),
        PassageQuestion("What is a problem in big cities?", ["Few shops", "Too much traffic", "No museums"], 1),
        PassageQuestion("Why do some people prefer small towns?", ["Life is quieter and cheaper", "There are more cinemas", "Houses are bigger"], 0),
      ],
      vocab: [("traffic", "tráfico"), ("noisy", "ruidoso"), ("expensive", "caro"), ("quiet", "tranquilo")],
    ),
    Passage(
      id: 'p_a2_lost',
      title: 'The lost wallet',
      level: 'A2',
      kind: 'story',
      text: "Sara found a wallet on the street. Inside there was some money and an identity card. She looked at the address and saw that the owner lived two streets away.\nShe went to the house and knocked on the door. An old man opened it. He was very surprised and happy. \"Thank you,\" he said. \"This wallet has all my money for the month.\" He wanted to give her a reward, but she said no.",
      translation: "Sara encontró una cartera en la calle. Dentro había algo de dinero y una tarjeta de identidad. Miró la dirección y vio que el dueño vivía a dos calles de distancia.\nFue a la casa y llamó a la puerta. Un hombre mayor abrió. Estaba muy sorprendido y contento. «Gracias», dijo. «Esta cartera tiene todo mi dinero del mes». Quiso darle una recompensa, pero ella dijo que no.",
      questions: [
        PassageQuestion("What did Sara find?", ["A phone", "A wallet", "A key"], 1),
        PassageQuestion("Where did the owner live?", ["Two streets away", "In another town", "Next to Sara"], 0),
        PassageQuestion("What did Sara say to the reward?", ["She said yes", "She said no", "She asked for more"], 1),
      ],
      vocab: [("wallet", "cartera"), ("owner", "dueño"), ("knock", "llamar a la puerta"), ("reward", "recompensa")],
    ),
    Passage(
      id: 'p_b1_remote',
      title: 'Working from home',
      level: 'B1',
      kind: 'info',
      text: "In recent years, more and more people have started working from home. For many, the biggest advantage is saving time: they no longer have to spend an hour travelling to the office every day. They can also organise their day more freely.\nHowever, remote work is not perfect. Some people feel lonely and find it difficult to separate work from free time. Experts suggest keeping a fixed schedule and having a quiet place to work. If you do that, working from home can be both productive and comfortable.",
      translation: "En los últimos años, cada vez más personas han empezado a trabajar desde casa. Para muchas, la mayor ventaja es ahorrar tiempo: ya no tienen que pasar una hora viajando a la oficina cada día. También pueden organizar su día con más libertad.\nSin embargo, el trabajo remoto no es perfecto. Algunas personas se sienten solas y les cuesta separar el trabajo del tiempo libre. Los expertos sugieren mantener un horario fijo y tener un lugar tranquilo para trabajar. Si lo haces, trabajar desde casa puede ser productivo y cómodo.",
      questions: [
        PassageQuestion("What is the biggest advantage for many people?", ["Higher salaries", "Saving travel time", "Fewer meetings"], 1),
        PassageQuestion("What problem do some people have?", ["They feel lonely", "They work too little", "They lose their computer"], 0),
        PassageQuestion("What do experts recommend?", ["Working at night", "A fixed schedule and a quiet place", "Using the phone more"], 1),
      ],
      vocab: [("advantage", "ventaja"), ("schedule", "horario"), ("lonely", "solo, solitario"), ("productive", "productivo")],
    ),
    Passage(
      id: 'p_b1_move',
      title: 'A big decision',
      level: 'B1',
      kind: 'story',
      text: "Elena had lived in the same town all her life when she got a job offer in another country. At first she was excited, but then she started to worry. She would have to leave her family and friends, and she didn't speak the language very well.\nAfter a long talk with her sister, she decided to accept the job. \"If I don't try, I'll always wonder what could have happened,\" she said. Six months later, she had new friends and could hold a conversation without any problem. She still misses home, but she has never regretted her decision.",
      translation: "Elena había vivido en el mismo pueblo toda su vida cuando recibió una oferta de trabajo en otro país. Al principio estaba emocionada, pero luego empezó a preocuparse. Tendría que dejar a su familia y a sus amigos, y no hablaba muy bien el idioma.\nTras una larga charla con su hermana, decidió aceptar el trabajo. «Si no lo intento, siempre me preguntaré qué podría haber pasado», dijo. Seis meses después, tenía nuevos amigos y podía mantener una conversación sin problema. Todavía extraña su casa, pero nunca se ha arrepentido de su decisión.",
      questions: [
        PassageQuestion("Why did Elena start to worry?", ["The salary was low", "She had to leave her family and friends", "She didn't like the job"], 1),
        PassageQuestion("Who did she talk to?", ["Her sister", "Her boss", "Her neighbor"], 0),
        PassageQuestion("How does she feel about her decision now?", ["She regrets it", "She has never regretted it", "She is not sure"], 1),
      ],
      vocab: [("job offer", "oferta de trabajo"), ("worry", "preocuparse"), ("accept", "aceptar"), ("regret", "arrepentirse")],
    ),
    Passage(
      id: 'p_b1_sleep',
      title: 'Why sleep matters',
      level: 'B1',
      kind: 'info',
      text: "Many adults need between seven and nine hours of sleep every night, but a large number of people sleep much less. Lack of sleep can make it harder to concentrate and remember things. In the long term, it can also affect your health.\nThere are simple habits that can help. Try to go to bed at the same time every night, avoid screens for an hour before sleeping and do not drink coffee in the evening. Small changes like these often make a big difference.",
      translation: "Muchos adultos necesitan entre siete y nueve horas de sueño cada noche, pero muchas personas duermen mucho menos. La falta de sueño puede dificultar la concentración y el recuerdo. A largo plazo, también puede afectar tu salud.\nHay hábitos sencillos que ayudan. Intenta acostarte a la misma hora cada noche, evita las pantallas una hora antes de dormir y no tomes café por la tarde. Pequeños cambios como estos suelen marcar una gran diferencia.",
      questions: [
        PassageQuestion("How much sleep do many adults need?", ["Five to six hours", "Seven to nine hours", "Ten to twelve hours"], 1),
        PassageQuestion("What can lack of sleep affect?", ["Only your mood", "Concentration, memory and health", "Only your appetite"], 1),
        PassageQuestion("Which habit is recommended?", ["Drinking coffee at night", "Using screens before bed", "Going to bed at the same time"], 2),
      ],
      vocab: [("lack of", "falta de"), ("concentrate", "concentrarse"), ("habit", "hábito"), ("avoid", "evitar")],
    ),
  ];
}
