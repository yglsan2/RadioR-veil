import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../core/app_logger.dart';
import '../core/app_theme.dart';
import '../core/feature_flags.dart';
import '../data/composer_motifs.dart';
import '../models/composer_note.dart';
import '../models/composer_score.dart';
import '../services/composer_wav_renderer.dart';
import '../services/ringtone_preview_service.dart';
import '../services/ringtone_storage_service.dart';
import '../services/sound_feedback_service.dart';
import '../widgets/app_bar_logo.dart';
import '../widgets/composer_keypad.dart';

/// Écran compositeur de sonnerie : motifs prédéfinis, édition de notes, polyphonie (Premium).
class ComposerScreen extends StatefulWidget {
  const ComposerScreen({super.key, this.initialScore});

  /// Partition pré-remplie (ex. après « Fredonner »).
  final ComposerScore? initialScore;

  @override
  State<ComposerScreen> createState() => _ComposerScreenState();
}

class _ComposerScreenState extends State<ComposerScreen> {
  late ComposerScore _score;
  int _selectedVoiceIndex = 0;
  bool _isPremium = false;
  String? _previewPath;
  int _keypadDuration = 4;
  int _keypadOctave = 2;

  List<ComposerNote> get _currentVoice =>
      _score.voices.length > _selectedVoiceIndex
          ? List.from(_score.voices[_selectedVoiceIndex])
          : [];

  set _currentVoice(List<ComposerNote> v) {
    final voices = _score.voices.map((e) => List<ComposerNote>.from(e)).toList();
    while (voices.length <= _selectedVoiceIndex) {
      voices.add([]);
    }
    voices[_selectedVoiceIndex] = List.from(v);
    setState(() => _score = ComposerScore(voices: voices, bpm: _score.bpm));
  }

  @override
  void initState() {
    super.initState();
    _score = widget.initialScore ?? const ComposerScore(voices: [[]], bpm: 120);
    FeatureFlags.isPremium.then((v) {
      if (mounted) setState(() => _isPremium = v);
    });
  }

  @override
  void dispose() {
    RingtonePreviewService.instance.stop();
    _deletePreviewFile();
    super.dispose();
  }

  Future<void> _deletePreviewFile() async {
    if (_previewPath != null) {
      try {
        final f = File(_previewPath!);
        if (await f.exists()) await f.delete();
      } catch (_) {}
      _previewPath = null;
    }
  }

  Future<void> _playTestSound() async {
    try {
      await RingtonePreviewService.instance.stop();
      await _deletePreviewFile();
      final testScore = ComposerScore(
        voices: [[
          const ComposerNote(duration: 4, noteIndex: 0, octave: 2),
          const ComposerNote(duration: 4, isRest: true),
          const ComposerNote(duration: 4, noteIndex: 4, octave: 2),
        ]],
        bpm: 120,
      );
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/composer_test_${DateTime.now().millisecondsSinceEpoch}.wav';
      final rendered = await ComposerWavRenderer.renderToFile(testScore, path);
      if (rendered == null || !mounted) return;
      _previewPath = rendered;
      try {
        await RingtonePreviewService.instance.play(rendered, maxDuration: const Duration(seconds: 3));
      } catch (e, st) {
        AppLogger.error('ComposerScreen._playTestSound play', e, st);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Impossible de lire le son de test.')),
          );
        }
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Si vous entendez Do — Mi, le son fonctionne.')),
        );
      }
    } catch (e, st) {
      AppLogger.error('ComposerScreen._playTestSound', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors du test sonore.')),
        );
      }
    } finally {
      _deletePreviewFile();
    }
  }

  Future<void> _playPreview() async {
    await RingtonePreviewService.instance.stop();
    await _deletePreviewFile();
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/composer_preview_${DateTime.now().millisecondsSinceEpoch}.wav';
    final rendered = await ComposerWavRenderer.renderToFile(_score, path);
    if (rendered == null || !mounted) return;
    _previewPath = rendered;
    await RingtonePreviewService.instance.play(rendered, maxDuration: const Duration(seconds: 30));
  }

  Future<void> _save() async {
    final hasNotes = _score.voices.any((v) => v.isNotEmpty);
    if (!hasNotes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoutez au moins une note ou un motif.')),
      );
      return;
    }
    try {
      final name = await showDialog<String>(
        context: context,
        builder: (ctx) {
          final c = TextEditingController(text: 'Ma sonnerie');
          return AlertDialog(
            title: const Text('Nom de la sonnerie'),
            content: TextField(
              controller: c,
              decoration: const InputDecoration(
                hintText: 'Ma sonnerie',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
              onSubmitted: (s) => Navigator.pop(ctx, s.trim().isEmpty ? 'Ma sonnerie' : s),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  SoundFeedbackService.maybePlayClick();
                  Navigator.pop(ctx);
                },
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () {
                  SoundFeedbackService.maybePlayClick();
                  Navigator.pop(ctx, c.text.trim().isEmpty ? 'Ma sonnerie' : c.text.trim());
                },
                child: const Text('Enregistrer'),
              ),
            ],
          );
        },
      );
      if (name == null || !mounted) return;
      final path = await RingtoneStorageService.saveComposedRingtone(_score, name);
      if (!mounted) return;
      if (path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Sonnerie enregistrée. Vous pouvez la choisir dans la liste.'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) Navigator.of(context).pop(path);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Erreur lors de l\'enregistrement.'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e, st) {
      if (!mounted) return;
      debugPrint('composer _save error: $e $st');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors de l\'enregistrement.')),
      );
    }
  }

  void _appendMotif(ComposerMotif motif) {
    final voice = _currentVoice;
    voice.addAll(motif.notes);
    _currentVoice = voice;
  }

  void _addNote(ComposerNote note) {
    final voice = _currentVoice;
    voice.add(note);
    _currentVoice = voice;
  }

  void _addRest() {
    final voice = _currentVoice;
    voice.add(ComposerNote(duration: _keypadDuration, isRest: true));
    _currentVoice = voice;
  }

  void _removeNoteAt(int index) {
    final voice = _currentVoice;
    if (index < 0 || index >= voice.length) return;
    voice.removeAt(index);
    _currentVoice = voice;
  }

  void _setBpm(int bpm) {
    setState(() => _score = _score.copyWith(bpm: bpm.clamp(60, 240)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const AppBarLogo(),
        actions: [
          IconButton(
            icon: const Icon(Icons.volume_up_rounded),
            onPressed: () {
              SoundFeedbackService.maybePlayClick();
              _playTestSound();
            },
            tooltip: 'Test son (vérifier les haut-parleurs)',
          ),
          IconButton(
            icon: const Icon(Icons.play_arrow_rounded),
            onPressed: () {
              SoundFeedbackService.maybePlayClick();
              _playPreview();
            },
            tooltip: 'Écouter la partition',
          ),
          IconButton(
            icon: const Icon(Icons.save_rounded),
            onPressed: () {
              SoundFeedbackService.maybePlayClick();
              _save();
            },
            tooltip: 'Enregistrer',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.screenPaddingH),
        children: [
          const Text('Motifs prédéfinis', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('Appuyez pour ajouter la mélodie à votre partition.', style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceMuted)),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: ComposerMotifs.all.map((m) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(m.label),
                    avatar: Text(m.icon, style: const TextStyle(fontSize: 16)),
                    onSelected: (_) => _appendMotif(m),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Text('Tempo (BPM)', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 12),
              Expanded(
                child: Slider(
                  value: _score.bpm.toDouble(),
                  min: 60,
                  max: 200,
                  divisions: 28,
                  label: '${_score.bpm} BPM',
                  onChanged: (v) {
                    SoundFeedbackService.maybePlaySlide();
                    _setBpm(v.round());
                  },
                ),
              ),
              SizedBox(width: 32, child: Text('${_score.bpm}', style: theme.textTheme.titleSmall)),
            ],
          ),
          if (_isPremium) ...[
            const SizedBox(height: 8),
            const Text('Polyphonie (MeloClock Pro)', style: TextStyle(fontSize: 14)),
            const SizedBox(height: 6),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('Mono')),
                ButtonSegment(value: 2, label: Text('2 voix')),
                ButtonSegment(value: 3, label: Text('3 voix')),
                ButtonSegment(value: 4, label: Text('4 voix')),
              ],
              selected: {_score.voiceCount},
              onSelectionChanged: (s) {
                SoundFeedbackService.maybePlayClick();
                final n = s.first;
                var voices = _score.voices.map((e) => List<ComposerNote>.from(e)).toList();
                while (voices.length < n) {
                  voices.add([]);
                }
                voices = voices.take(n).toList();
                setState(() {
                  _score = ComposerScore(voices: voices, bpm: _score.bpm);
                  if (_selectedVoiceIndex >= _score.voiceCount) {
                    _selectedVoiceIndex = _score.voiceCount - 1;
                  }
                });
              },
            ),
            if (_score.voiceCount > 1) ...[
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: List.generate(
                  _score.voiceCount,
                  (i) => ButtonSegment(value: i, label: Text('Voix ${i + 1}')),
                ),
                selected: {_selectedVoiceIndex},
                onSelectionChanged: (s) {
                SoundFeedbackService.maybePlayClick();
                setState(() => _selectedVoiceIndex = s.first);
              },
              ),
            ],
          ],
          const SizedBox(height: 16),
          Text(
            _score.voiceCount > 1 ? 'Voix ${_selectedVoiceIndex + 1}' : 'Ma mélodie',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ComposerKeypad(
            currentDuration: _keypadDuration,
            currentOctave: _keypadOctave,
            onDurationChanged: (d) => setState(() => _keypadDuration = d),
            onOctaveChanged: (o) => setState(() => _keypadOctave = o),
            onNotePressed: _addNote,
            onRestPressed: _addRest,
          ),
          const SizedBox(height: 16),
          const Text('Partition', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (_currentVoice.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.music_off_rounded, size: 48, color: theme.colorScheme.outline),
                      const SizedBox(height: 8),
                      Text(
                        'Aucune note. Utilisez un motif ci-dessus ou ajoutez des notes.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.outline),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Builder(
              builder: (context) {
                try {
                  final voice = _currentVoice;
                  debugPrint('ComposerScreen Wrap voice.length=${voice.length}');
                  return Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: List.generate(voice.length, (i) {
                      if (i < 0 || i >= voice.length) {
                        debugPrint('ComposerScreen List.generate out of range i=$i length=${voice.length}');
                        return const SizedBox.shrink();
                      }
                      final n = voice[i];
                      return Chip(
                        label: Text(n.toDisplayString()),
                        onDeleted: () => _removeNoteAt(i),
                        deleteIcon: const Icon(Icons.close, size: 18),
                      );
                    }),
                  );
                } catch (e, st) {
                  debugPrint('ComposerScreen Wrap ERROR: $e');
                  debugPrint('$st');
                  return const SizedBox.shrink();
                }
              },
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
