import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import '../core/app_theme.dart';
import '../utils/voice_alarm_parser.dart';

/// Affiche un dialogue d'écoute vocale et retourne [VoiceAlarmResult] si une heure est reconnue.
Future<VoiceAlarmResult?> showVoiceAlarmDialog(BuildContext context) async {
  return showDialog<VoiceAlarmResult?>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const _VoiceAlarmDialog(),
  );
}

class _VoiceAlarmDialog extends StatefulWidget {
  const _VoiceAlarmDialog();

  @override
  State<_VoiceAlarmDialog> createState() => _VoiceAlarmDialogState();
}

class _VoiceAlarmDialogState extends State<_VoiceAlarmDialog> {
  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  bool _listening = false;
  String _status = 'Initialisation...';
  String _recognized = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    try {
      final ok = await _speech.initialize(
        onError: (e) => _onError(e.errorMsg),
        onStatus: (s) => setState(() => _status = s),
      );
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _initialized = false;
          _error = 'Reconnaissance vocale indisponible';
        });
        return;
      }
      setState(() => _initialized = true);
      final hasPermission = await _speech.hasPermission;
      if (!mounted) return;
      if (!hasPermission) {
        setState(() => _error = 'Autorisez le micro dans les paramètres');
        return;
      }
      await _speech.listen(
        onResult: _onResult,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
        localeId: 'fr_FR',
        listenOptions: SpeechListenOptions(partialResults: true),
      );
      if (mounted) setState(() => _listening = _speech.isListening);
    } catch (e) {
      if (mounted) {
        setState(() {
          _initialized = false;
          _error = 'Reconnaissance vocale indisponible sur cet appareil.';
        });
      }
    }
  }

  void _onError(String msg) {
    if (mounted) setState(() => _error = msg);
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted) return;
    final text = result.recognizedWords;
    if (text.isEmpty) return;
    setState(() => _recognized = text);
    final parsed = VoiceAlarmParser.parse(text);
    if (parsed != null) {
      _speech.stop();
      Navigator.of(context).pop(parsed);
    }
  }

  @override
  void dispose() {
    if (_speech.isListening) _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppTheme.surfaceCard,
      title: const Text('Créer un réveil à la voix'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: const TextStyle(color: AppTheme.destructive, fontSize: 14),
              ),
            ),
          Text(
            _status,
            style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 13),
          ),
          if (_recognized.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '"$_recognized"',
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Exemples : 7h, 7h30, demain 8h',
            style: TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (_speech.isListening) _speech.stop();
            Navigator.of(context).pop();
          },
          child: const Text('Annuler'),
        ),
        if (_initialized && !_listening && _error == null)
          FilledButton(
            onPressed: () => _start(),
            child: const Text('Réessayer'),
          ),
      ],
    );
  }
}
