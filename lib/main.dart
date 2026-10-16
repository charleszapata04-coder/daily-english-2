import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Carga los datos de formato de fecha en español (usados en Home para
  // mostrar "jueves 15 de octubre").
  await initializeDateFormatting('es');

  final appState = AppState();
  // No se espera (await) el bootstrap a propósito: la UI muestra un
  // indicador de carga (_RootDecider) mientras termina de leer el
  // almacenamiento local, en vez de bloquear el primer frame.
  // ignore: discarded_futures
  appState.bootstrap();

  runApp(
    ChangeNotifierProvider.value(
      value: appState,
      child: const DailyEnglishApp(),
    ),
  );
}
