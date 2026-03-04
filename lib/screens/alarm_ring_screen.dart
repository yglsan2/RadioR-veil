import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/alarm_provider.dart';
import '../core/app_logger.dart';
import '../core/app_theme.dart';
import '../core/feature_flags.dart';
import '../services/alarm_scheduler_service.dart';
import '../premium/models/alarm_event.dart';
import '../premium/services/stats_service.dart';
import '../models/alarm_model.dart';
import '../premium/services/rhythm_puzzle_service.dart';
import '../premium/services/live_midi_alarm_service.dart';
import '../premium/widgets/rhythm_puzzle_overlay.dart';
import '../widgets/alarm_challenge_overlay.dart';

/// Écran affiché quand un réveil sonne : boutons Snooze et Arrêter, option puzzle (Premium).
class AlarmRingScreen extends StatefulWidget {
  const AlarmRingScreen({super.key, required this.settings});

  final AlarmSettings settings;

  @override
  State<AlarmRingScreen> createState() => _AlarmRingScreenState();
}

class _AlarmRingScreenState extends State<AlarmRingScreen> {
  bool _showPuzzle = false;
  bool _showChallenge = false;
  AlarmModel? _challengeAlarm;
  late RhythmPuzzleService _puzzle;
  final LiveMidiAlarmService _liveMidi = LiveMidiAlarmService();

  @override
  void initState() {
    super.initState();
    _puzzle = RhythmPuzzleService()..generate(90);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startLiveMidiIfNeeded());
  }

  Future<void> _startLiveMidiIfNeeded() async {
    if (!mounted) return;
    final premium = await FeatureFlags.isPremium;
    if (!premium || !mounted) return;
    final alarm = context.read<AlarmProvider>().getAlarmByNativeId(widget.settings.id);
    if (alarm?.useLiveMidi == true) _liveMidi.start();
  }

  /// Arrête la sonnerie, enregistre l'événement (stats), reprogramme la prochaine occurrence et quitte.
  Future<void> _stopAlarmAndExit() async {
    await _liveMidi.stop();
    if (!mounted) return;
    final provider = context.read<AlarmProvider>();
    final alarm = provider.getAlarmByNativeId(widget.settings.id);
    try {
      await Alarm.stop(widget.settings.id);
      if (alarm != null) {
        final snoozeCount = provider.getSnoozeCount(widget.settings.id);
        await StatsService.recordAlarmStopped(AlarmEvent(
          alarmId: alarm.id,
          nativeId: alarm.nativeId,
          occurredAt: DateTime.now(),
          snoozeCount: snoozeCount,
          soundAssetPath: alarm.soundAssetPath,
        ));
        provider.clearSnoozeCount(widget.settings.id);
        await provider.rescheduleAfterRing(widget.settings.id);
      }
    } catch (e, st) {
      AppLogger.error('_stopAlarmAndExit failed', e, st);
    } finally {
      if (mounted) Navigator.of(context).pop();
    }
  }

  /// Met le réveil en snooze (arrêt + reprogrammation dans X minutes) et quitte.
  Future<void> _onSnoozePressed() async {
    await _liveMidi.stop();
    if (!mounted) return;
    final provider = context.read<AlarmProvider>();
    final alarm = provider.getAlarmByNativeId(widget.settings.id);
    if (alarm == null) return;
    try {
      provider.incrementSnoozeCount(widget.settings.id);
      await Alarm.stop(widget.settings.id);
      await AlarmSchedulerService.scheduleSnooze(
        alarm,
        Duration(minutes: alarm.snoozeMinutes),
      );
    } catch (e, st) {
      AppLogger.error('_onSnoozePressed failed', e, st);
    } finally {
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _onStopPressed() async {
    final provider = context.read<AlarmProvider>();
    final alarm = provider.getAlarmByNativeId(widget.settings.id);
    if (alarm != null && alarm.hasChallenge) {
      setState(() {
        _showChallenge = true;
        _challengeAlarm = alarm;
      });
      return;
    }
    final isPremium = await FeatureFlags.isPremium;
    if (!mounted) return;
    if (isPremium && !_showPuzzle) {
      setState(() => _showPuzzle = true);
      return;
    }
    await _stopAlarmAndExit();
  }

  void _onPuzzleSuccess() {
    _stopAlarmAndExit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface),
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  Icon(
                    Icons.alarm_rounded,
                    size: 88,
                    color: AppTheme.onSurface.withValues(alpha: 0.95),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'MeloClock',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w300,
                      color: AppTheme.onSurfaceVariant,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      widget.settings.notificationSettings.body,
                      style: TextStyle(
                        fontSize: 20,
                        color: AppTheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const Spacer(flex: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Consumer<AlarmProvider>(
                      builder: (context, provider, _) {
                        final alarm = provider.getAlarmByNativeId(widget.settings.id);
                        final snoozeAllowed = alarm?.snoozeEnabled ?? true;
                        final atMaxSnooze = alarm != null &&
                            alarm.maxSnoozeCount != null &&
                            provider.getSnoozeCount(widget.settings.id) >= alarm.maxSnoozeCount!;
                        final showSnooze = snoozeAllowed && !atMaxSnooze;
                        return Row(
                          children: [
                            if (showSnooze) ...[
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _onSnoozePressed,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(56),
                                    padding: const EdgeInsets.symmetric(vertical: 18),
                                  ),
                                  child: const Text('Snooze', style: TextStyle(fontSize: 17)),
                                ),
                              ),
                              const SizedBox(width: 16),
                            ],
                            Expanded(
                              flex: showSnooze ? 2 : 1,
                              child: FilledButton(
                                onPressed: _onStopPressed,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(56),
                                  padding: const EdgeInsets.symmetric(vertical: 18),
                                ),
                                child: const Text('Arrêter le réveil', style: TextStyle(fontSize: 17)),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
          if (_showPuzzle)
            RhythmPuzzleOverlay(
              puzzle: _puzzle,
              onSuccess: _onPuzzleSuccess,
              onSkip: () {
                setState(() => _showPuzzle = false);
                _stopAlarmAndExit();
              },
            ),
          if (_showChallenge && _challengeAlarm != null)
            AlarmChallengeOverlay(
              alarm: _challengeAlarm!,
              onSuccess: _stopAlarmAndExit,
              onSkip: () {
                setState(() => _showChallenge = false);
                _stopAlarmAndExit();
              },
            ),
        ],
      ),
    );
  }
}
