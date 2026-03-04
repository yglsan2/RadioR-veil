import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../core/app_theme.dart';
import '../models/alarm_model.dart';

/// Overlay de défi pour éteindre l'alarme (maths, secousses, marcher, code-barres).
class AlarmChallengeOverlay extends StatefulWidget {
  const AlarmChallengeOverlay({
    super.key,
    required this.alarm,
    required this.onSuccess,
    this.onSkip,
  });

  final AlarmModel alarm;
  final VoidCallback onSuccess;
  final VoidCallback? onSkip;

  @override
  State<AlarmChallengeOverlay> createState() => _AlarmChallengeOverlayState();
}

class _AlarmChallengeOverlayState extends State<AlarmChallengeOverlay> {
  late int _mathAnswer;
  late String _mathQuestion;
  final _answerController = TextEditingController();
  final _answerFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.alarm.challengeType == AlarmChallengeType.math) {
      _generateMath();
    }
  }

  void _generateMath() {
    final r = math.Random();
    final a = r.nextInt(15) + 1;
    final b = r.nextInt(15) + 1;
    final op = r.nextInt(2);
    if (op == 0) {
      _mathQuestion = '$a + $b = ?';
      _mathAnswer = a + b;
    } else {
      final big = a > b ? a : b;
      final small = a > b ? b : a;
      _mathQuestion = '$big - $small = ?';
      _mathAnswer = big - small;
    }
  }

  @override
  void dispose() {
    _answerController.dispose();
    _answerFocus.dispose();
    super.dispose();
  }

  void _validateMath() {
    final entered = int.tryParse(_answerController.text.trim());
    if (entered == _mathAnswer) {
      widget.onSuccess();
    } else {
      _generateMath();
      _answerController.clear();
      if (mounted) setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Faux. Nouveau calcul.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.alarm.challengeType) {
      case AlarmChallengeType.math:
        return _buildMath();
      case AlarmChallengeType.shake:
        return _BuildShakeChallenge(
          targetCount: widget.alarm.challengeShakeCount,
          onSuccess: widget.onSuccess,
          onSkip: widget.onSkip,
        );
      case AlarmChallengeType.walk:
        return _BuildWalkChallenge(
          targetSteps: widget.alarm.challengeWalkSteps,
          onSuccess: widget.onSuccess,
          onSkip: widget.onSkip,
        );
      case AlarmChallengeType.barcode:
        return _BuildBarcodeChallenge(
          expectedValue: widget.alarm.challengeBarcodeValue ?? '',
          onSuccess: widget.onSuccess,
          onSkip: widget.onSkip,
        );
      case AlarmChallengeType.none:
        return const SizedBox.shrink();
    }
  }

  Widget _buildMath() {
    return Container(
      color: AppTheme.surfaceCard.withValues(alpha: 0.98),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Résolvez le calcul pour éteindre',
                style: TextStyle(
                  fontSize: 18,
                  color: AppTheme.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _mathQuestion,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _answerController,
                focusNode: _answerFocus,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Réponse',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _validateMath(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _validateMath,
                child: const Text('Valider'),
              ),
              if (widget.onSkip != null) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: widget.onSkip,
                  child: const Text('Passer'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Défi secousses : compteur + accéléromètre.
class _BuildShakeChallenge extends StatefulWidget {
  const _BuildShakeChallenge({
    required this.targetCount,
    required this.onSuccess,
    this.onSkip,
  });

  final int targetCount;
  final VoidCallback onSuccess;
  final VoidCallback? onSkip;

  @override
  State<_BuildShakeChallenge> createState() => _BuildShakeChallengeState();
}

class _BuildShakeChallengeState extends State<_BuildShakeChallenge> {
  int _count = 0;
  StreamSubscription<AccelerometerEvent>? _sub;
  double _lastMag = 0;
  bool _cooldown = false;

  @override
  void initState() {
    super.initState();
    _sub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 100),
    ).listen((e) {
      final mag = (e.x * e.x + e.y * e.y + e.z * e.z);
      if (_cooldown) {
        _lastMag = mag;
        return;
      }
      if (mag > 150 && _lastMag < 100) {
        _cooldown = true;
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _cooldown = false;
        });
        if (mounted) {
          setState(() {
            _count++;
            if (_count >= widget.targetCount) {
              _sub?.cancel();
              widget.onSuccess();
            }
          });
        }
      }
      _lastMag = mag;
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surfaceCard.withValues(alpha: 0.98),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.vibration_rounded, size: 56, color: AppTheme.primary),
              const SizedBox(height: 16),
              const Text(
                'Secouez le téléphone',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
              ),
              const SizedBox(height: 8),
              Text(
                '$_count / ${widget.targetCount}',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppTheme.primary),
              ),
              if (widget.onSkip != null) ...[
                const SizedBox(height: 24),
                TextButton(onPressed: widget.onSkip, child: const Text('Passer')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Défi marcher : détection de pas via accéléromètre.
class _BuildWalkChallenge extends StatefulWidget {
  const _BuildWalkChallenge({
    required this.targetSteps,
    required this.onSuccess,
    this.onSkip,
  });

  final int targetSteps;
  final VoidCallback onSuccess;
  final VoidCallback? onSkip;

  @override
  State<_BuildWalkChallenge> createState() => _BuildWalkChallengeState();
}

class _BuildWalkChallengeState extends State<_BuildWalkChallenge> {
  int _steps = 0;
  StreamSubscription<AccelerometerEvent>? _sub;
  final List<double> _zSamples = [];
  bool _peak = false;

  @override
  void initState() {
    super.initState();
    _sub = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 150),
    ).listen((e) {
      final z = e.z;
      _zSamples.add(z);
      if (_zSamples.length > 10) _zSamples.removeAt(0);
      if (_zSamples.length < 8) return;
      final avg = _zSamples.reduce((a, b) => a + b) / _zSamples.length;
      if (z > avg + 2 && !_peak) {
        _peak = true;
        if (mounted) {
          setState(() {
            _steps++;
            if (_steps >= widget.targetSteps) {
              _sub?.cancel();
              widget.onSuccess();
            }
          });
        }
      } else if (z < avg) {
        _peak = false;
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surfaceCard.withValues(alpha: 0.98),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.directions_walk_rounded, size: 56, color: AppTheme.primary),
              const SizedBox(height: 16),
              const Text(
                'Levez-vous et marchez',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
              ),
              const SizedBox(height: 8),
              Text(
                '$_steps / ${widget.targetSteps} pas',
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.primary),
              ),
              if (widget.onSkip != null) ...[
                const SizedBox(height: 24),
                TextButton(onPressed: widget.onSkip, child: const Text('Passer')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Défi scanner : camera + vérification du code.
class _BuildBarcodeChallenge extends StatefulWidget {
  const _BuildBarcodeChallenge({
    required this.expectedValue,
    required this.onSuccess,
    this.onSkip,
  });

  final String expectedValue;
  final VoidCallback onSuccess;
  final VoidCallback? onSkip;

  @override
  State<_BuildBarcodeChallenge> createState() => _BuildBarcodeChallengeState();
}

class _BuildBarcodeChallengeState extends State<_BuildBarcodeChallenge> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    final list = capture.barcodes;
    if (list.isEmpty) return;
    final raw = list.first.rawValue;
    if (raw != null && raw.trim() == widget.expectedValue.trim() && mounted) {
      widget.onSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Stack(
        children: [
          MobileScanner(controller: _controller, onDetect: _onDetect),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Scannez le code pour éteindre l\'alarme',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                ),
                if (widget.onSkip != null)
                  TextButton(
                    onPressed: widget.onSkip,
                    child: const Text('Passer', style: TextStyle(color: Colors.white70)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
