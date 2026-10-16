/// Agrupa lecciones dentro de un nivel. En esta primera fase solo existe
/// una unidad de demostración (ver data/demo_content.dart).
class CourseUnit {
  final String id;
  final String title;
  final String levelCode;
  final List<String> lessonIds;

  const CourseUnit({
    required this.id,
    required this.title,
    required this.levelCode,
    required this.lessonIds,
  });
}
