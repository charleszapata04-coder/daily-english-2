import 'storage_service.dart';

/// Calcula y actualiza la racha de días de estudio consecutivos.
/// Regla: estudiar en un día nuevo que es el día siguiente al último
/// estudiado incrementa la racha; estudiar de nuevo el mismo día no la
/// cambia; dejar pasar más de un día la reinicia a 1.
class StreakService {
  final StorageService storage;
  StreakService(this.storage);

  Future<int> registerStudyToday() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final last = await storage.readLastStudyDate();
    final currentStreak = await storage.readStreak();

    int newStreak;
    if (last == null) {
      newStreak = 1;
    } else {
      final lastDay = DateTime(last.year, last.month, last.day);
      final diff = today.difference(lastDay).inDays;
      if (diff == 0) {
        newStreak = currentStreak == 0 ? 1 : currentStreak;
      } else if (diff == 1) {
        newStreak = currentStreak + 1;
      } else {
        newStreak = 1;
      }
    }

    await storage.writeStreak(newStreak);
    await storage.writeLastStudyDate(today);
    return newStreak;
  }

  Future<int> currentStreak() => storage.readStreak();
}
