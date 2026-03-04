import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../core/app_logger.dart';
import '../core/app_theme.dart';
import '../core/privacy_consent_service.dart';
import '../models/composer_score.dart';
import '../services/composer_wav_renderer.dart';
import '../services/hum_to_melody_service.dart';
import '../services/ringtone_storage_service.dart';
import 'composer_screen.dart';

/// Écran « Fredonner » : enregistrement puis conversion en mélodie type compositeur.
class HumToRingtoneScreen extends StatefulWidget {
  const HumToRingtoneScreen({super.key});

  @override
  State<HumToRingtoneScreen> createState() => _HumToRingtoneScreenState();
}

class _HumToRingtoneScreenState extends State<HumToRingtoneScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isAnalyzing = false;
  int _seconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    await PrivacyConsentService.showMicrophoneExplanationIfNeeded(context);
    if (!mounted) return;
    final hasPermission = await _recorder.hasPermission(request: true);
    if (!hasPermission || !mounted) return;
    try {
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/hum_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: path,
      );
      if (!mounted) return;
      setState(() {
        _isRecording = true;
        _seconds = 0;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => _seconds++);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Impossible de démarrer l\'enregistrement: $e')),
        );
      }
    }
  }

  Future<void> _stopAndAnalyze() async {
    _timer?.cancel();
    ComposerScore? score;
    try {
      final path = await _recorder.stop();
      if (!mounted || path == null) return;
      setState(() {
        _isRecording = false;
        _isAnalyzing = true;
      });
      try {
        score = await HumToMelodyService.analyzeRecording(path);
      } catch (e, st) {
        AppLogger.error('HumToRingtoneScreen._stopAndAnalyze analyzeRecording', e, st);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Erreur lors de l\'analyse de l\'enregistrement.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
      if (!mounted) return;
      if (score == null || score.singleVoice.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Aucune mélodie détectée. Fredonnez plus fort ou plus longtemps.'),
            ),
          );
        }
        return;
      }
      await _showFormatChoice(score);
    } catch (e, st) {
      AppLogger.error('HumToRingtoneScreen._stopAndAnalyze', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur inattendue. Réessayez.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  /// Affiche le choix : sonnerie compositeur (touches téléphone) ou fichier WAV/MP3.
  Future<void> _showFormatChoice(ComposerScore score) async {
    if (!mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Comment enregistrer votre mélodie ?',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.piano_rounded),
                title: const Text('Sonnerie compositeur (touches téléphone)'),
                subtitle: const Text('Éditer puis enregistrer comme sonnerie'),
                onTap: () => Navigator.pop(ctx, 'composer'),
              ),
              ListTile(
                leading: const Icon(Icons.audio_file_rounded),
                title: const Text('Fichier WAV'),
                subtitle: const Text('Ajouter aux sonneries ou exporter où vous voulez'),
                onTap: () => Navigator.pop(ctx, 'wav'),
              ),
              ListTile(
                leading: const Icon(Icons.music_note_rounded),
                title: const Text('Fichier MP3'),
                subtitle: const Text('Bientôt disponible'),
                onTap: () {
                  Navigator.pop(ctx, 'mp3');
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'composer':
        final path = await Navigator.of(context).push<String>(
          MaterialPageRoute(
            builder: (_) => ComposerScreen(initialScore: score),
          ),
        );
        if (mounted && path != null) Navigator.of(context).pop(path);
        break;
      case 'wav':
        await _showWavOptions(score);
        break;
      case 'mp3':
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Export MP3 à venir dans une prochaine mise à jour.')),
          );
        }
        break;
    }
  }

  /// Options pour le fichier WAV : ajouter aux sonneries ou exporter vers un fichier.
  Future<void> _showWavOptions(ComposerScore score) async {
    if (!mounted) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Fichier WAV',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded),
                title: const Text('Ajouter aux sonneries'),
                subtitle: const Text('Disponible dans la liste des sonneries'),
                onTap: () => Navigator.pop(ctx, 'add'),
              ),
              ListTile(
                leading: const Icon(Icons.save_alt_rounded),
                title: const Text('Exporter vers un fichier'),
                subtitle: const Text('Enregistrer où vous voulez sur l\'appareil'),
                onTap: () => Navigator.pop(ctx, 'export'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    final label = 'Fredonné ${DateFormat('dd/MM HH:mm').format(DateTime.now())}';
    if (action == 'add') {
      final path = await RingtoneStorageService.saveComposedRingtone(score, label);
      if (mounted) {
        if (path != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sonnerie ajoutée.')),
          );
          Navigator.of(context).pop(path);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erreur lors de l\'enregistrement.')),
          );
        }
      }
      return;
    }
    if (action == 'export') {
      if (!context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final navigator = Navigator.of(context);
      final wavBytes = ComposerWavRenderer.scoreToWav(score);
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Enregistrer la mélodie en WAV',
        fileName: 'melodie_fredonnee_${DateTime.now().millisecondsSinceEpoch}.wav',
        type: FileType.custom,
        allowedExtensions: ['wav'],
        bytes: wavBytes,
      );
      if (!context.mounted) return;
      if (savePath != null && savePath.isNotEmpty) {
        try {
          await File(savePath).writeAsBytes(wavBytes);
        } catch (_) {}
        messenger.showSnackBar(
          const SnackBar(content: Text('Fichier enregistré.')),
        );
      }
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fredonner une mélodie'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppTheme.screenPaddingH),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isRecording ? Icons.mic_rounded : Icons.music_note_rounded,
              size: 80,
              color: _isRecording ? Colors.red : Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              _isRecording
                  ? 'Enregistrement… $_seconds s'
                  : _isAnalyzing
                      ? 'Analyse en cours…'
                      : 'Fredonnez une courte mélodie (5–15 s)',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (!_isRecording && !_isAnalyzing)
              const Text(
                'Appuyez sur le micro, fredonnez ou sifflez, puis arrêtez. On en fera une sonnerie.',
                style: TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 32),
            if (_isAnalyzing)
              const CircularProgressIndicator()
            else
              Semantics(
                label: _isRecording ? 'Arrêter l\'enregistrement et convertir en mélodie' : 'Démarrer l\'enregistrement au micro pour fredonner une mélodie',
                button: true,
                child: FilledButton.icon(
                  onPressed: _isRecording ? _stopAndAnalyze : _startRecording,
                  icon: Icon(_isRecording ? Icons.stop_rounded : Icons.mic_rounded),
                  label: Text(_isRecording ? 'Arrêter et convertir' : 'Démarrer l\'enregistrement'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: _isRecording ? Colors.red : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
