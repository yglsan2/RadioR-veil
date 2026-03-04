import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_bar_logo.dart';

/// Écran Politique de confidentialité (RGPD).
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AppBarLogo(),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.screenPaddingH),
        children: [
          _Section(
            title: '1. Responsable du traitement',
            child: const Text(
              'Les données collectées par l\'application MeloClock sont traitées localement sur votre appareil. '
              'Le responsable du traitement est l\'éditeur de l\'application.',
            ),
          ),
          _Section(
            title: '2. Données collectées et finalités',
            child: const Text(
              '• Données de réveils (heure, sonnerie, paramètres) : stockées localement pour gérer vos alarmes.\n\n'
              '• Microphone : utilisé uniquement si vous activez la fonction « Fredonner une mélodie ». '
              'L\'enregistrement est traité sur l\'appareil pour générer une sonnerie ; aucun envoi sur internet.\n\n'
              '• Caméra : utilisée uniquement si vous scannez un code-barres (ex. médicament). Aucune image n\'est transmise.\n\n'
              '• Position : utilisée uniquement si vous activez la météo ou les trajets, pour afficher des informations locales.',
            ),
          ),
          _Section(
            title: '3. Base légale et consentement',
            child: const Text(
              'L\'application vous demande l\'autorisation (micro, caméra, notifications, etc.) au moment où la fonction est utilisée pour la première fois. '
              'Vous pouvez refuser ou révoquer ces autorisations dans les paramètres de votre appareil.',
            ),
          ),
          _Section(
            title: '4. Durée de conservation',
            child: const Text(
              'Les données restent sur votre appareil tant que l\'application est installée. '
              'La désinstallation supprime les données locales.',
            ),
          ),
          _Section(
            title: '5. Vos droits (RGPD)',
            child: const Text(
              'Vous disposez d\'un droit d\'accès, de rectification, d\'effacement et de limitation du traitement. '
              'Les données étant stockées localement, vous pouvez les gérer via l\'application ou en la désinstallant.',
            ),
          ),
          _Section(
            title: '6. Accessibilité (RGAA)',
            child: const Text(
              'Nous nous efforçons de rendre l\'application accessible (labels, contraste, navigation). '
              'Si vous rencontrez des difficultés, contactez le support.',
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const SizedBox(height: 8),
          DefaultTextStyle(
            style: Theme.of(context).textTheme.bodyMedium ?? const TextStyle(),
            child: child,
          ),
        ],
      ),
    );
  }
}
