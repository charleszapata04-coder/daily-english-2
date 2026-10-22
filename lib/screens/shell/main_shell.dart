import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        // La barra es translúcida pero NO se usa `extendBody`: así los botones
        // fijos al fondo de Repaso y Clase nunca quedan tapados.
        bottomNavigationBar: _GlassNavBar(index: _index, onTap: goTo),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

/// Barra inferior con efecto de vidrio (desenfoque translúcido), un
/// indicador en forma de píldora que se desliza y un pequeño rebote del
/// icono activo.
class _GlassNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _GlassNavBar({required this.index, required this.onTap});

  static const _items = [
    _NavItem(CupertinoIcons.house_fill, 'Inicio'),
    _NavItem(CupertinoIcons.book_fill, 'Curso'),
    _NavItem(CupertinoIcons.rectangle_stack_fill, 'Vocabulario'),
    _NavItem(CupertinoIcons.arrow_clockwise, 'Repaso'),
    _NavItem(CupertinoIcons.chart_bar_fill, 'Progreso'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final base = theme.bottomNavigationBarTheme.backgroundColor ??
        (dark ? AppColors.darkSurface : AppColors.lightSurface);
    final idle = dark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            color: base.withOpacity(0.92),
            border: Border(
              top: BorderSide(
                color: (dark ? AppColors.darkBorder : AppColors.lightBorder).withOpacity(0.6),
                width: 0.6,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
              child: Row(
                children: [
                  for (var k = 0; k < _items.length; k++)
                    Expanded(
                      child: InkResponse(
                        onTap: () {
                          if (k != index) HapticFeedback.selectionClick();
                          onTap(k);
                        },
                        radius: 34,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                              decoration: BoxDecoration(
                                color: k == index
                                    ? AppColors.primary.withOpacity(0.14)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: AnimatedScale(
                                scale: k == index ? 1.15 : 1.0,
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutBack,
                                child: Icon(
                                  _items[k].icon,
                                  size: 22,
                                  color: k == index ? AppColors.primary : idle,
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: k == index ? FontWeight.w700 : FontWeight.w500,
                                color: k == index ? AppColors.primary : idle,
                              ),
                              child: Text(_items[k].label, maxLines: 1),
                            ),
                          ],
                        ),
                      ),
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
