import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'constants.dart';
import 'app_logger.dart';
import '../screens/privacy_policy_screen.dart';

/// RGPD : affichage du consentement / information à la première utilisation.
class PrivacyConsentService {
  PrivacyConsentService._();

  /// Affiche une fois la bannière de consentement RGPD (données, finalités, accès).
  /// Retourne true si l'utilisateur a validé ou si déjà vu.
  static Future<bool> showConsentIfNeeded(BuildContext context) async {
    if (!context.mounted) return false;
    final navigator = Navigator.of(context);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(AppConstants.keyPrivacyConsentSeen) == true) {
        return true;
      }
      if (!navigator.mounted) return false;
      final ok = await showDialog<bool>(
        context: navigator.context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Respect de votre vie privée'),
          content: const SingleChildScrollView(
            child: Text(
              'MeloClock utilise certaines données et capteurs uniquement sur votre appareil :\n\n'
              '• Notifications et alarmes pour vos réveils\n'
              '• Micro (optionnel) pour enregistrer une mélodie fredonnée\n'
              '• Caméra (optionnel) pour scanner des codes-barres\n'
              '• Position (optionnel) pour la météo et les trajets\n\n'
              'Aucune donnée personnelle n\'est envoyée sur des serveurs sans votre action. '
              'Vous pouvez consulter la Politique de confidentialité dans Réglages.',
            ),
          ),
          actions: [
            Semantics(
              label: 'Accepter et fermer',
              button: true,
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Compris'),
              ),
            ),
            Semantics(
              label: 'Ouvrir la politique de confidentialité',
              button: true,
              child: TextButton(
                onPressed: () async {
                  await Navigator.of(ctx).push(
                    MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                  );
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop(true);
                  }
                },
                child: const Text('Politique de confidentialité'),
              ),
            ),
          ],
        ),
      );
      await prefs.setBool(AppConstants.keyPrivacyConsentSeen, true);
      return ok ?? true;
    } catch (e, st) {
      AppLogger.warning('PrivacyConsentService.showConsentIfNeeded', e);
      AppLogger.debug('showConsentIfNeeded stack', st);
      return true;
    }
  }

  /// Affiche une fois l\'explication pour le micro, puis retourne true (demande système à faire après).
  static Future<bool> showMicrophoneExplanationIfNeeded(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(AppConstants.keyMicroPermissionExplained) == true) {
        return true;
      }
      if (!context.mounted) return false;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Utilisation du micro'),
          content: const Text(
            'Pour enregistrer votre mélodie fredonnée, l\'application a besoin d\'accéder au micro.\n\n'
            'L\'enregistrement est traité uniquement sur votre appareil pour créer la sonnerie. '
            'Aucun envoi sur internet.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Compris'),
            ),
          ],
        ),
      );
      await prefs.setBool(AppConstants.keyMicroPermissionExplained, true);
      return true;
    } catch (e, _) {
      AppLogger.warning('PrivacyConsentService.showMicrophoneExplanationIfNeeded', e);
      return true;
    }
  }

  /// Affiche une fois l\'explication pour la caméra (ex. scan code-barres).
  static Future<bool> showCameraExplanationIfNeeded(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(AppConstants.keyCameraPermissionExplained) == true) {
        return true;
      }
      if (!context.mounted) return false;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Utilisation de la caméra'),
          content: const Text(
            'Pour scanner un code-barres, l\'application a besoin d\'accéder à la caméra.\n\n'
            'Les images sont utilisées uniquement pour lire le code ; aucune image n\'est enregistrée ni envoyée.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Compris'),
            ),
          ],
        ),
      );
      await prefs.setBool(AppConstants.keyCameraPermissionExplained, true);
      return true;
    } catch (e, _) {
      AppLogger.warning('PrivacyConsentService.showCameraExplanationIfNeeded', e);
      return true;
    }
  }
}
