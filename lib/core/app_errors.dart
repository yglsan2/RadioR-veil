/// Erreurs applicatives avec message utilisateur ([userMessage]).
///
/// Hiérarchie sealed : [AlarmScheduleError], [AlarmCancelError], [StorageError],
/// [PermissionError], [InitError].
sealed class AppError {
  const AppError();
  /// Message à afficher à l'utilisateur (SnackBar, dialogue).
  String get userMessage;
}

/// Échec de programmation d'un réveil (plugin alarm).
class AlarmScheduleError extends AppError {
  const AlarmScheduleError([this.detail]);
  final String? detail;
  @override
  String get userMessage =>
      detail != null
          ? 'Impossible de programmer le réveil : $detail'
          : 'Impossible de programmer le réveil.';
}

/// Échec d'annulation d'un réveil natif.
class AlarmCancelError extends AppError {
  const AlarmCancelError([this.detail]);
  final String? detail;
  @override
  String get userMessage =>
      detail != null
          ? 'Impossible d\'annuler le réveil : $detail'
          : 'Impossible d\'annuler le réveil.';
}

/// Erreur de lecture/écriture SharedPreferences (réveils).
class StorageError extends AppError {
  const StorageError([this.detail]);
  final String? detail;
  @override
  String get userMessage =>
      detail != null
          ? 'Erreur de sauvegarde : $detail'
          : 'Erreur de sauvegarde des réveils.';
}

/// Permission refusée ou indisponible.
class PermissionError extends AppError {
  const PermissionError([this.detail]);
  final String? detail;
  @override
  String get userMessage =>
      detail != null
          ? 'Permission requise : $detail'
          : 'Une permission est requise pour les réveils.';
}

/// Erreur au démarrage (ex. init du plugin alarm).
class InitError extends AppError {
  const InitError([this.detail]);
  final String? detail;
  @override
  String get userMessage =>
      detail != null
          ? 'Erreur au démarrage : $detail'
          : 'Erreur au démarrage de l\'application.';
}
