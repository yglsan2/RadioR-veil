import 'composer_note.dart';

/// Partition du compositeur : une ou plusieurs voix (mono ou polyphonie).
///
/// [voices] : liste de pistes ; une seule = monophonie, 2–4 = polyphonie (Premium).
/// [bpm] : tempo en battements par minute (défaut 120).
class ComposerScore {
  const ComposerScore({
    required this.voices,
    this.bpm = 120,
  });

  final List<List<ComposerNote>> voices;
  final int bpm;

  bool get isPolyphonic => voices.length > 1;
  int get voiceCount => voices.length;

  ComposerScore copyWith({
    List<List<ComposerNote>>? voices,
    int? bpm,
  }) =>
      ComposerScore(
        voices: voices ?? this.voices,
        bpm: bpm ?? this.bpm,
      );

  /// Voie unique (mono) pour compatibilité.
  List<ComposerNote> get singleVoice =>
      voices.isEmpty ? [] : voices.first;

  Map<String, dynamic> toJson() => {
        'v': voices.map((v) => v.map((n) => n.toJson()).toList()).toList(),
        'b': bpm,
      };

  static ComposerScore fromJson(Map<String, dynamic> json) {
    final v = json['v'];
    List<List<ComposerNote>> list = [];
    if (v is List) {
      for (final row in v) {
        if (row is List) {
          list.add(row
              .map((e) => ComposerNote.fromJson(e as Map<String, dynamic>))
              .toList());
        }
      }
    }
    if (list.isEmpty) list.add([]);
    return ComposerScore(
      voices: list,
      bpm: json['b'] as int? ?? 120,
    );
  }
}
