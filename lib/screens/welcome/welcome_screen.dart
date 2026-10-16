import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import '../../theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../onboarding/onboarding_flow.dart';

/// Pantalla de bienvenida. Nombre y textos centralizados aquí arriba para
/// poder cambiarlos fácilmente más adelante.
class WelcomeScreen extends StatelessWidget {
  static const String appName = 'Daily English';
  static const String tagline =
      'Una clase diaria, veinte palabras nuevas y el ritmo justo para\n'
      'hablar inglés con confianza.';

  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(flex: 3),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(28),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  CupertinoIcons.book_fill,
                  color: AppColors.primary,
                  size: 48,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                appName,
                style: theme.textTheme.displayLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                tagline,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.textTheme.bodyMedium?.color,
                ),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 4),
              PrimaryButton(
                label: 'Comenzar',
                trailingIcon: CupertinoIcons.forward,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OnboardingFlow()),
                  );
                },
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'El inicio de sesión con cuenta llegará en una '
                        'fase posterior. Por ahora, usa "Comenzar".',
                      ),
                    ),
                  );
                },
                child: const Text('Ya tengo una cuenta'),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
