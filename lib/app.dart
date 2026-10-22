import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/shell/main_shell.dart';
import 'services/speech_service.dart';
import 'screens/welcome/welcome_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

/// Widget raíz. Decide si mostrar la bienvenida (onboarding pendiente) o
/// ir directo al shell principal, según el perfil cargado desde disco.
class DailyEnglishApp extends StatefulWidget {
  const DailyEnglishApp({super.key});

  @override
  State<DailyEnglishApp> createState() => _DailyEnglishAppState();
}

class _DailyEnglishAppState extends State<DailyEnglishApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Calienta la voz un instante después de abrir, para que la primera
    // frase no tarde.
    Future<void>.delayed(const Duration(seconds: 2), SpeechService.instance.warmUp);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // ignore: discarded_futures
      context.read<AppState>().flush();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textScale = context.select<AppState, double>((s) => s.profile.textScale);
    final themeName = context.select<AppState, String>((s) => s.profile.themeMode);
    final mode = themeName == 'dark'
        ? ThemeMode.dark
        : themeName == 'light'
            ? ThemeMode.light
            : ThemeMode.system;
    return MaterialApp(
      title: 'Daily English',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      themeAnimationDuration: Duration.zero,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const _RootDecider(),
    );
  }
}

class _RootDecider extends StatelessWidget {
  const _RootDecider();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    if (appState.loading) {
      return const _Splash();
    }
    if (appState.bootError != null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No se pudo cargar la app',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: SelectableText(appState.bootError!),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => appState.bootstrap(),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (appState.profile.onboardingComplete) {
      return const MainShell();
    }
    return const WelcomeScreen();
  }
}

/// Pantalla de carga con el logo mientras se lee el progreso guardado.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF14704A), Color(0xFF1B8A5A), Color(0xFF2FB5A0)],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.book_fill, color: Colors.white, size: 84),
              SizedBox(height: 18),
              Text(
                'Daily English',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
