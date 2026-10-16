import '../models/user_profile.dart';

/// Fuente central de sustitución de variables de personalización.
///
/// El contenido de las clases (ver `data/demo_content.dart`) guarda su
/// texto ORIGINAL con variables de plantilla (`{{userName}}`,
/// `{{userAge}}`, `{{userAgeInWords}}`) en los pocos lugares donde tiene
/// sentido pedagógico usar el nombre o la edad real del alumno — nunca
/// reescribimos el archivo de la lección con el dato personal, así que
/// el contenido original y los datos personales quedan siempre
/// separados (los datos solo se insertan en memoria, al mostrar el
/// texto en pantalla).
///
/// Si el perfil no tiene nombre o edad todavía, se usan valores
/// genéricos ("Alex", 20 años) para que la clase nunca se bloquee por
/// falta de datos personales.
class PersonalizationService {
  static const String _fallbackName = 'Alex';
  static const int _fallbackAge = 20;

  /// Sustituye `{{userName}}`, `{{userAge}}` y `{{userAgeInWords}}` en
  /// [template] usando los datos de [profile]. Si no hay ninguna
  /// variable en el texto, lo devuelve sin cambios (operación barata).
  static String apply(String template, UserProfile profile) {
    if (!template.contains('{{')) return template;
    final name = profile.name.trim().isEmpty ? _fallbackName : profile.name.trim();
    final age = profile.age ?? _fallbackAge;
    return template
        .replaceAll('{{userName}}', name)
        .replaceAll('{{userAgeInWords}}', numberToWords(age))
        .replaceAll('{{userAge}}', '$age');
  }

  /// Aplica [apply] a cada elemento de una lista (secciones de
  /// narración, por ejemplo), preservando el orden.
  static List<String> applyAll(List<String> templates, UserProfile profile) {
    return templates.map((t) => apply(t, profile)).toList(growable: false);
  }

  static const List<String> _ones = [
    'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight',
    'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen',
    'sixteen', 'seventeen', 'eighteen', 'nineteen',
  ];
  static const List<String> _tens = [
    '', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy',
    'eighty', 'ninety',
  ];

  /// Convierte un número entero (pensado para edades, 0-129) a su forma
  /// escrita en inglés, con guion en los compuestos ("twenty-two").
  static String numberToWords(int n) {
    if (n < 0) return numberToWords(-n);
    if (n < 20) return _ones[n];
    if (n < 100) {
      final tens = _tens[n ~/ 10];
      final rest = n % 10;
      return rest == 0 ? tens : '$tens-${_ones[rest]}';
    }
    if (n < 130) {
      final rest = n % 100;
      return rest == 0 ? 'one hundred' : 'one hundred ${numberToWords(rest)}';
    }
    // Fuera del rango esperado para una edad: se devuelve el número tal
    // cual en vez de fallar o mostrar un texto incorrecto.
    return '$n';
  }
}
