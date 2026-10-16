import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import '../../theme/app_colors.dart';
import '../home/home_screen.dart';
import '../lesson/course_screen.dart';
import '../progress/progress_screen.dart';
import '../review/review_screen.dart';
import '../vocabulary/vocabulary_screen.dart';

/// Contenedor con la barra de navegación inferior de 5 secciones:
/// Inicio, Curso, Vocabulario, Repaso, Progreso. Todas abren pantallas
/// funcionales (ninguna pestaña queda vacía).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _screens = [
    HomeScreen(),
    CourseScreen(),
    VocabularyScreen(),
    ReviewScreen(),
    ProgressScreen(),
  ];

  void goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return MainShellNavigator(
      goTo: goTo,
      child: Scaffold(
        // Solo se construye la pestaña activa (no IndexedStack): así Repaso
        // y Vocabulario reconstruyen su cola/datos cada vez que se entra, y
        // ven las palabras recién desbloqueadas o vencidas.
        body: _screens[_index],
        // Nota deliberada: NO se usa `extendBody: true` aquí. Un efecto de
        // vidrio esmerilado detrás de la barra (como el de iOS) requiere
        // que el contenido se extienda debajo de ella, pero varias
        // pantallas (Repaso, Clase) tienen botones fijos al fondo que
        // quedarían parcialmente ocultos tras la barra sin poder
        // verificarlo en este entorno sin SDK de Flutter. Se prioriza que
        // ningún botón real quede inalcanzable sobre el efecto visual.
        bottomNavigationBar: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).bottomNavigationBarTheme.backgroundColor,
              border: Border(
                top: BorderSide(
                  color: AppColors.lightBorder.withOpacity(0.4),
                  width: 0.6,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: BottomNavigationBar(
                currentIndex: _index,
                onTap: goTo,
                backgroundColor: Colors.transparent,
                elevation: 0,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.house_fill),
                    label: 'Inicio',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.book_fill),
                    label: 'Curso',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.rectangle_stack_fill),
                    label: 'Vocabulario',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.arrow_clockwise),
                    label: 'Repaso',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(CupertinoIcons.chart_bar_fill),
                    label: 'Progreso',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Acceso simple para que cualquier pantalla hija cambie de pestaña
/// (p.ej. el botón "Continuar" del Home navega a Curso).
class MainShellNavigator extends InheritedWidget {
  final void Function(int index) goTo;

  const MainShellNavigator({
    super.key,
    required this.goTo,
    required super.child,
  });

  static MainShellNavigator? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MainShellNavigator>();
  }

  @override
  bool updateShouldNotify(MainShellNavigator oldWidget) => false;
}
