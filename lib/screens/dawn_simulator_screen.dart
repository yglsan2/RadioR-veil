import 'dart:async';
import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';

/// Écran simulateur d'aube : luminosité progressive (noir → lumière chaude).
class DawnSimulatorScreen extends StatefulWidget {
  const DawnSimulatorScreen({
    super.key,
    required this.durationMinutes,
    this.dawnAlarmId,
  });

  final int durationMinutes;
  /// Si défini, on arrête cette alarme (notification aube) à l'ouverture.
  final int? dawnAlarmId;

  @override
  State<DawnSimulatorScreen> createState() => _DawnSimulatorScreenState();
}

class _DawnSimulatorScreenState extends State<DawnSimulatorScreen> {
  double _progress = 0.0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.dawnAlarmId != null) {
      Alarm.stop(widget.dawnAlarmId!);
    }
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    const step = Duration(seconds: 2);
    final totalSteps = (widget.durationMinutes * 60 / step.inSeconds).round();
    var stepCount = 0;
    _timer = Timer.periodic(step, (_) {
      stepCount++;
      if (!mounted) return;
      setState(() {
        _progress = (stepCount / totalSteps).clamp(0.0, 1.0);
        if (_progress >= 1.0) _timer?.cancel();
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final warm = Color.lerp(
      const Color(0xFF0D0D12),
      const Color(0xFFFFE4C4),
      _progress,
    )!;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: warm,
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              Text(
                'Simulateur d\'aube',
                style: TextStyle(
                  color: warm.computeLuminance() > 0.3 ? Colors.black87 : Colors.white70,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(_progress * 100).round()} %',
                style: TextStyle(
                  color: warm.computeLuminance() > 0.3 ? Colors.black54 : Colors.white54,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: LinearProgressIndicator(
                  value: _progress,
                  backgroundColor: AppTheme.surfaceCard,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                ),
              ),
              const SizedBox(height: 32),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Fermer',
                  style: TextStyle(
                    color: warm.computeLuminance() > 0.3 ? Colors.black87 : Colors.white70,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
