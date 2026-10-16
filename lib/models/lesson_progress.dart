/// Progreso del estudiante en una lección concreta. Es un registro de
/// progreso -> no se mezcla con la info "de catálogo" de Lesson.
class LessonProgress {
  final String lessonId;
  final bool completed;
  final int exercisesTotal;
  final int exercisesCorrect;
  final DateTime? completedAt;

  const LessonProgress({
    required this.lessonId,
    required this.completed,
    required this.exercisesTotal,
    required this.exercisesCorrect,
    this.completedAt,
  });

  double get accuracy =>
      exercisesTotal == 0 ? 0 : exercisesCorrect / exercisesTotal;

  LessonProgress copyWith({
    bool? completed,
    int? exercisesTotal,
    int? exercisesCorrect,
    DateTime? completedAt,
  }) {
    return LessonProgress(
      lessonId: lessonId,
      completed: completed ?? this.completed,
      exercisesTotal: exercisesTotal ?? this.exercisesTotal,
      exercisesCorrect: exercisesCorrect ?? this.exercisesCorrect,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'lessonId': lessonId,
        'completed': completed,
        'exercisesTotal': exercisesTotal,
        'exercisesCorrect': exercisesCorrect,
        'completedAt': completedAt?.toIso8601String(),
      };

  factory LessonProgress.fromJson(Map<String, dynamic> json) {
    return LessonProgress(
      lessonId: json['lessonId'] as String,
      completed: json['completed'] as bool? ?? false,
      exercisesTotal: json['exercisesTotal'] as int? ?? 0,
      exercisesCorrect: json['exercisesCorrect'] as int? ?? 0,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'] as String)
          : null,
    );
  }
}
