/// Option de sonnerie (asset ou étiquette pour son système).
class RingtoneOption {
  const RingtoneOption({
    required this.id,
    required this.label,
    this.assetPath,
    this.isSystemDefault = false,
  });

  final String id;
  final String label;
  final String? assetPath;
  final bool isSystemDefault;

  static const RingtoneOption systemDefault = RingtoneOption(
    id: 'system',
    label: 'Son par défaut',
    isSystemDefault: true,
  );

  /// Sonneries suggérées : ajoutez les fichiers dans assets/sounds/.
  static const List<RingtoneOption> suggested = [
    systemDefault,
    RingtoneOption(
      id: 'morning',
      label: 'Morning (ambient)',
      assetPath: 'assets/sounds/morning.mp3',
    ),
    RingtoneOption(
      id: 'piano',
      label: 'Piano doux',
      assetPath: 'assets/sounds/piano.mp3',
    ),
    RingtoneOption(
      id: 'nature',
      label: 'Nature',
      assetPath: 'assets/sounds/nature.mp3',
    ),
  ];
}
