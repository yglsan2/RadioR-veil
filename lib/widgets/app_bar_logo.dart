import 'package:flutter/material.dart';

/// Logo de l’application pour la barre d’outils (AppBar).
/// À utiliser comme [AppBar.title] pour afficher le logo sur chaque page.
class AppBarLogo extends StatelessWidget {
  const AppBarLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo_bleu.png',
      height: 32,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Text(
        'MeloClock',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w300,
              letterSpacing: -0.5,
            ),
      ),
    );
  }
}
