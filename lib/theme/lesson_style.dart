import 'package:flutter/material.dart';

/// Color por nivel y emoji por tema para dar identidad a cada clase.
class LessonStyle {
  LessonStyle._();

  static Color color(String level) {
    switch (level) {
      case 'A1':
        return const Color(0xFF3B74D1);
      case 'A2':
        return const Color(0xFF1F9FA6);
      case 'B1':
        return const Color(0xFFD98A1F);
      case 'B2':
        return const Color(0xFF8E54D6);
      case 'C1':
        return const Color(0xFFD1453B);
      case 'C2':
        return const Color(0xFFB8860B);
      default:
        return const Color(0xFF1B8A5A);
    }
  }

  static const List<(String, String)> _emoji = [
    ('alfabeto', '🔤'), ('deletre', '✏️'), ('saludo', '👋'), ('pronombre', '🙋'),
    ('pregunta', '❓'), ('número', '🔢'), ('país', '🌎'), ('familia', '👨‍👩‍👧'),
    ('abuelo', '👵'), ('amigo', '🤝'), ('profesion', '💼'), ('casa', '🏠'),
    ('mueble', '🛋️'), ('tecnolog', '💻'), ('desayuno', '🥞'), ('fruta', '🍎'),
    ('carne', '🍖'), ('cena', '🍽️'), ('restaurante', '🍴'), ('días', '📅'),
    ('meses', '🗓️'), ('hora', '⏰'), ('ciudad', '🏙️'), ('transporte', '🚌'),
    ('direccion', '🧭'), ('viaj', '✈️'), ('rutina', '⏰'), ('trabajo', '💼'),
    ('color', '🎨'), ('cuerpo', '🧍'), ('salud', '🩺'), ('ropa', '👕'),
    ('clima', '☀️'), ('naturaleza', '🌿'), ('pasado', '🕰️'), ('futuro', '🔮'),
    ('plan', '📝'), ('compar', '⚖️'), ('tienda', '🛍️'), ('dinero', '💰'),
    ('hotel', '🏨'), ('aeropuerto', '🛫'), ('turismo', '📸'), ('médico', '🩺'),
    ('deporte', '⚽'), ('cine', '🎬'), ('sentimiento', '❤️'), ('teléfono', '📞'),
    ('internet', '🌐'), ('correo', '✉️'), ('condicional', '🔀'), ('pasiva', '🔁'),
    ('indirecto', '💬'), ('relativ', '🔗'), ('phrasal', '🧩'), ('modismo', '🎭'),
    ('colocacion', '🧲'), ('conector', '🔗'), ('noticia', '📰'), ('emocion', '💭'),
    ('ambiente', '🌍'), ('economía', '📈'), ('arte', '🖼️'), ('ciencia', '🔬'),
  ];

  static String emoji(String title, String level) {
    final t = title.toLowerCase();
    for (final (k, e) in _emoji) {
      if (t.contains(k)) return e;
    }
    switch (level) {
      case 'A1':
        return '📗';
      case 'A2':
        return '📘';
      case 'B1':
        return '📙';
      case 'B2':
        return '🎓';
      case 'C1':
        return '🏆';
      case 'C2':
        return '👑';
      default:
        return '🌱';
    }
  }
}
