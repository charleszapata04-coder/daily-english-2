/// Representa el curso completo (por ahora, solo A0→A2 con una unidad de
/// demostración). `totalLessons` se usa para calcular el avance general.
class Course {
  final String id;
  final String title;
  final List<String> unitIds;
  final int totalLessons;

  const Course({
    required this.id,
    required this.title,
    required this.unitIds,
    required this.totalLessons,
  });
}
