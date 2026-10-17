/// Nivel inicial elegido durante el onboarding.
enum StartingLevel { scratch, a1, a2 }

extension StartingLevelX on StartingLevel {
  String get label {
    switch (this) {
      case StartingLevel.scratch:
        return 'Empezar desde cero';
      case StartingLevel.a1:
        return 'Nivel A1';
      case StartingLevel.a2:
        return 'Nivel A2';
    }
  }

  String get code {
    switch (this) {
      case StartingLevel.scratch:
        return 'A0';
      case StartingLevel.a1:
        return 'A1';
      case StartingLevel.a2:
        return 'A2';
    }
  }

  static StartingLevel fromName(String name) {
    return StartingLevel.values.firstWhere(
      (e) => e.name == name,
      orElse: () => StartingLevel.scratch,
    );
  }
}

/// Objetivo diario de palabras/minutos. Guardamos minutos aproximados
/// como referencia visual; el conteo real de palabras viene del curso.
class DailyGoal {
  final String id;
  final String label;
  final int minutesPerDay;

  const DailyGoal({
    required this.id,
    required this.label,
    required this.minutesPerDay,
  });

  static const List<DailyGoal> options = [
    DailyGoal(id: 'light', label: 'Ligero · 5 min/día', minutesPerDay: 5),
    DailyGoal(id: 'regular', label: 'Regular · 10 min/día', minutesPerDay: 10),
    DailyGoal(id: 'intense', label: 'Intenso · 20 min/día', minutesPerDay: 20),
  ];

  static DailyGoal fromId(String id) {
    return options.firstWhere((g) => g.id == id, orElse: () => options[1]);
  }
}

/// Perfil local del estudiante. No implica autenticación remota: esto es
/// el "modo local de demostración" mencionado en el encargo (ver
/// services/storage_service.dart para la aclaración sobre auth futura).
///
/// `name` y `age` son la fuente central de datos de personalización: el
/// contenido de las clases nunca escribe el nombre o la edad del alumno
/// directamente (ver `services/personalization_service.dart`), siempre
/// los lee desde aquí. `explanationLanguage` y `currentLevel` (expuestos
/// como `level`) completan los campos pedidos para esa fuente central.
class UserProfile {
  final String name;
  final int? age;
  final String explanationLanguage;
  final StartingLevel level;
  final String dailyGoalId;
  final bool onboardingComplete;

  /// Máximo de tarjetas NUEVAS (nunca calificadas) que se ofrecen en una
  /// sola sesión de Repaso. Las palabras nuevas del día siempre están
  /// disponibles en Vocabulario independientemente de este límite; esto
  /// solo administra cuántas entran de una vez a la cola de repaso,
  /// igual que el límite de tarjetas nuevas de Anki.
  final int newCardsDailyLimit;

  /// Máximo de repasos (tarjetas ya calificadas antes, vencidas) que se
  /// procesan en una sola sesión. Si hay más vencidas, se muestran en la
  /// siguiente sesión en vez de forzar al alumno a hacerlas todas de una
  /// vez.
  final int reviewDailyLimit;

  /// Factor de tamaño de letra de toda la app (1.0 = normal).
  final double textScale;

  /// Tema: 'system', 'light' o 'dark'.
  final String themeMode;

  const UserProfile({
    required this.name,
    required this.age,
    required this.level,
    required this.dailyGoalId,
    required this.onboardingComplete,
    this.explanationLanguage = 'es',
    this.newCardsDailyLimit = 20,
    this.reviewDailyLimit = 60,
    this.textScale = 1.0,
    this.themeMode = 'system',
  });

  factory UserProfile.empty() => const UserProfile(
        name: '',
        age: null,
        level: StartingLevel.scratch,
        dailyGoalId: 'regular',
        onboardingComplete: false,
        explanationLanguage: 'es',
      );

  UserProfile copyWith({
    String? name,
    int? age,
    String? explanationLanguage,
    StartingLevel? level,
    String? dailyGoalId,
    bool? onboardingComplete,
    int? newCardsDailyLimit,
    int? reviewDailyLimit,
    double? textScale,
    String? themeMode,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      explanationLanguage: explanationLanguage ?? this.explanationLanguage,
      level: level ?? this.level,
      dailyGoalId: dailyGoalId ?? this.dailyGoalId,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      newCardsDailyLimit: newCardsDailyLimit ?? this.newCardsDailyLimit,
      reviewDailyLimit: reviewDailyLimit ?? this.reviewDailyLimit,
      textScale: textScale ?? this.textScale,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'explanationLanguage': explanationLanguage,
        'level': level.name,
        'dailyGoalId': dailyGoalId,
        'onboardingComplete': onboardingComplete,
        'newCardsDailyLimit': newCardsDailyLimit,
        'reviewDailyLimit': reviewDailyLimit,
        'textScale': textScale,
        'themeMode': themeMode,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        // 'nickname' es la clave antigua (antes de este campo llamarse
        // `name`): se lee como respaldo para no perder el perfil de
        // alguien que ya hubiera completado el onboarding anterior.
        name: json['name'] as String? ?? json['nickname'] as String? ?? '',
        age: json['age'] as int?,
        explanationLanguage: json['explanationLanguage'] as String? ?? 'es',
        level: StartingLevelX.fromName(json['level'] as String? ?? 'scratch'),
        dailyGoalId: json['dailyGoalId'] as String? ?? 'regular',
        onboardingComplete: json['onboardingComplete'] as bool? ?? false,
        newCardsDailyLimit: json['newCardsDailyLimit'] as int? ?? 20,
        reviewDailyLimit: json['reviewDailyLimit'] as int? ?? 60,
        textScale: (json['textScale'] as num?)?.toDouble() ?? 1.0,
        themeMode: json['themeMode'] as String? ?? 'system',
      );
}
