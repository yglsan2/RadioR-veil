import '../models/composer_note.dart';

/// Motif prédéfini pour le compositeur (style sonnerie téléphone).
class ComposerMotif {
  const ComposerMotif({
    required this.id,
    required this.label,
    required this.notes,
    this.icon = '🎵',
  });

  final String id;
  final String label;
  final List<ComposerNote> notes;
  final String icon;
}

/// Bibliothèque de motifs prédéfinis : mélodies courtes, faciles à combiner.
class ComposerMotifs {
  ComposerMotifs._();

  static const int c = 0, d = 2, e = 4, f = 5, g = 7, a = 9, b = 11;
  static const int cs = 1, ds = 3, fs = 6, gs = 8, as = 10;

  static List<ComposerNote> _r(int d) => [ComposerNote(duration: d, isRest: true)];

  static List<ComposerNote> _seq(List<Object> seq) {
    final out = <ComposerNote>[];
    for (var i = 0; i < seq.length;) {
      if (i + 1 >= seq.length) break;
      if (seq[i] is int && seq[i] as int == -1) {
        out.add(ComposerNote(duration: seq[i + 1] as int, isRest: true));
        i += 2;
      } else {
        final dur = seq[i] as int;
        final note = seq[i + 1] as int;
        final hasNext = i + 2 < seq.length && seq[i + 2] is int;
        final next = hasNext ? seq[i + 2] as int : null;
        final oct = (next != null && next >= 1 && next <= 3) ? next : 2;
        out.add(ComposerNote(duration: dur, noteIndex: note, octave: oct));
        i += (next != null && next >= 1 && next <= 3) ? 3 : 2;
      }
    }
    return out;
  }

  static final List<ComposerMotif> all = [
    ComposerMotif(
      id: 'reveil_doux',
      label: 'Réveil doux',
      icon: '🌅',
      notes: _seq([4, c, 4, e, 4, g, 4, c, 2, 4, e, 4, g, 4, b, 2, 4, g, 4, e, 4, c, 2, -1, 4]),
    ),
    ComposerMotif(
      id: 'petite_etoile',
      label: 'Petite étoile',
      icon: '⭐',
      notes: _seq([4, c, 4, c, 4, g, 4, g, 4, a, 4, a, 4, g, 2, 4, f, 4, f, 4, e, 4, e, 4, d, 4, d, 4, c, 2]),
    ),
    ComposerMotif(
      id: 'arpege',
      label: 'Arpège',
      icon: '🎹',
      notes: _seq([8, c, 8, e, 8, g, 8, c, 2, 8, c, 2, 8, g, 8, e, 8, c, 2, -1, 4]),
    ),
    ComposerMotif(
      id: 'tic_tac',
      label: 'Tic-tac',
      icon: '⏰',
      notes: _seq([8, c, 3, 8, g, 3, 8, c, 3, 8, g, 3, 8, c, 3, 8, g, 3, 4, e, 2, 4, c, 2]),
    ),
    ComposerMotif(
      id: 'montée',
      label: 'Montée',
      icon: '📈',
      notes: _seq([8, c, 8, d, 8, e, 8, f, 8, g, 8, a, 8, b, 8, c, 3, -1, 4]),
    ),
    ComposerMotif(
      id: 'descente',
      label: 'Descente',
      icon: '📉',
      notes: _seq([8, c, 3, 8, b, 8, a, 8, g, 8, f, 8, e, 8, d, 8, c, -1, 4]),
    ),
    ComposerMotif(
      id: 'fanfare',
      label: 'Mini fanfare',
      icon: '🎺',
      notes: _seq([4, c, 2, 4, e, 2, 4, g, 2, 4, c, 3, 2, 4, g, 2, 4, e, 2, 4, c, 2, -1, 4]),
    ),
    ComposerMotif(
      id: 'calm',
      label: 'Calme',
      icon: '😌',
      notes: _seq([2, g, 2, a, 2, g, 2, e, 2, c, -1, 4]),
    ),
    ComposerMotif(
      id: 'ping',
      label: 'Ping',
      icon: '🔔',
      notes: _seq([4, e, 3, 4, g, 3, 4, c, 3, 2, -1, 4]),
    ),
    ComposerMotif(
      id: 'marche',
      label: 'Marche',
      icon: '🚶',
      notes: _seq([4, c, 4, c, 4, g, 4, g, 4, a, 4, a, 4, g, 4, f, 4, f, 4, e, 4, e, 4, d, 4, d, 4, c, 2]),
    ),
    ComposerMotif(
      id: 'silence',
      label: 'Silence (1 temps)',
      icon: '🔇',
      notes: _r(4),
    ),
  ];

  static ComposerMotif? byId(String id) {
    try {
      return all.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }
}
