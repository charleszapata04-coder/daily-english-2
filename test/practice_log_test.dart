import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daily_english/services/feedback_service.dart';
import 'package:daily_english/services/practice_log.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('exactitud: null con pocos datos y valor con 5 o más intentos', () async {
    final log = PracticeLog.forTest();
    for (var i = 0; i < 4; i++) {
      await log.recordEvent('reading', true);
    }
    expect(log.accuracy('reading'), isNull);
    await log.recordEvent('reading', false);
    expect(log.accuracy('reading'), closeTo(0.8, 1e-9));
  });

  test('errores: se guardan, no se duplican y se limpian al acertar', () async {
    final log = PracticeLog.forTest();
    await log.recordError('l1|e1', ErrorType.spelling);
    await log.recordError('l1|e1', ErrorType.grammar);
    await log.recordError('l2|e2', ErrorType.grammar);
    expect(log.pendingErrorRefs(), ['l2|e2', 'l1|e1']);
    expect(log.errorCounts()[ErrorType.grammar], 2);
    await log.clearError('l1|e1');
    expect(log.pendingErrorRefs(), ['l2|e2']);
  });

  test('persistencia: los datos sobreviven a cerrar y abrir la app', () async {
    final a = PracticeLog.forTest();
    await a.recordEvent('listening', true);
    await a.recordError('l1|e1', ErrorType.vocabulary);
    await a.recordPassage('p_a1_morning', 'read', 2, 3);
    await a.recordTest('unit', 'u_saludos', 8, 10);

    final b = PracticeLog.forTest(); // "nueva sesión"
    await b.load();
    expect(b.eventCount('listening'), 1);
    expect(b.pendingErrorRefs(), ['l1|e1']);
    expect(b.passageResult('p_a1_morning', 'read')?.correct, 2);
    expect(b.bestUnitScore('u_saludos'), closeTo(0.8, 1e-9));
  });

  test('mejor resultado de unidad conserva el máximo', () async {
    final log = PracticeLog.forTest();
    await log.recordTest('unit', 'u1', 5, 10);
    await log.recordTest('unit', 'u1', 9, 10);
    await log.recordTest('unit', 'u1', 6, 10);
    expect(log.bestUnitScore('u1'), closeTo(0.9, 1e-9));
  });

  test('el historial de eventos tiene tope', () async {
    final original = PracticeLog.maxEvents;
    PracticeLog.maxEvents = 10;
    addTearDown(() => PracticeLog.maxEvents = original);
    final log = PracticeLog.forTest();
    for (var i = 0; i < 15; i++) {
      await log.recordEvent('vocabulary', true);
    }
    expect(log.eventCount('vocabulary'), 10);
  });
}
