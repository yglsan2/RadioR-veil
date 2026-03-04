/// Une note ou un silence pour le compositeur de sonnerie.
///
/// [duration] : dénominateur de la durée (4 = noire, 8 = croche, 16 = double-croche, etc.).
/// [isRest] : true = silence.
/// [noteIndex] : 0 = Do, 1 = Do#, 2 = Ré, ... 11 = Si (ignoré si [isRest]).
/// [octave] : 1 = grave, 2 = médium, 3 = aigu.
class ComposerNote {
  const ComposerNote({
    required this.duration,
    this.isRest = false,
    this.noteIndex = 0,
    this.octave = 2,
    this.dotted = false,
  });

  /// Dénominateur : 2 = blanche, 4 = noire, 8 = croche, 16 = double-croche, 32 = triple-croche.
  final int duration;
  final bool isRest;
  final int noteIndex;
  final int octave;
  final bool dotted;

  double get durationMultiplier => dotted ? 1.5 : 1.0;

  static const List<String> noteNames = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'
  ];

  /// Noms en français pour l’affichage (Do, Ré, Mi…).
  static const List<String> noteNamesFr = [
    'Do', 'Do#', 'Ré', 'Ré#', 'Mi', 'Fa', 'Fa#', 'Sol', 'Sol#', 'La', 'La#', 'Si'
  ];

  String get noteName => noteNames[noteIndex % 12];
  String get noteNameFr => noteNamesFr[noteIndex % 12];

  String toDisplayString() {
    if (isRest) return 'Silence ($duration)';
    final d = _durationLabel;
    return '$d $noteNameFr ($octave)';
  }

  String get _durationLabel {
    switch (duration) {
      case 2: return 'Blanche';
      case 4: return dotted ? 'Noire.' : 'Noire';
      case 8: return dotted ? 'Croche.' : 'Croche';
      case 16: return dotted ? 'Double.' : 'Double';
      case 32: return 'Triple';
      default: return '$duration';
    }
  }

  ComposerNote copyWith({
    int? duration,
    bool? isRest,
    int? noteIndex,
    int? octave,
    bool? dotted,
  }) =>
      ComposerNote(
        duration: duration ?? this.duration,
        isRest: isRest ?? this.isRest,
        noteIndex: noteIndex ?? this.noteIndex,
        octave: octave ?? this.octave,
        dotted: dotted ?? this.dotted,
      );

  Map<String, dynamic> toJson() => {
        'd': duration,
        'r': isRest,
        'n': noteIndex,
        'o': octave,
        't': dotted,
      };

  static ComposerNote fromJson(Map<String, dynamic> json) => ComposerNote(
        duration: json['d'] as int? ?? 4,
        isRest: json['r'] as bool? ?? false,
        noteIndex: json['n'] as int? ?? 0,
        octave: json['o'] as int? ?? 2,
        dotted: json['t'] as bool? ?? false,
      );
}
