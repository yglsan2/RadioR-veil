import 'dart:async';
import 'dart:io';
import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/app_logger.dart';
import '../core/app_theme.dart';
import '../core/constants.dart';
import '../core/feature_flags.dart';
import '../core/permissions_service.dart';
import '../core/privacy_consent_service.dart';
import '../models/alarm_model.dart';
import '../providers/alarm_provider.dart';
import '../services/settings_service.dart';
import '../widgets/voice_alarm_dialog.dart';
import '../widgets/day_info_card.dart';
import '../services/alarm_scheduler_service.dart';
import '../services/sound_feedback_service.dart';
import '../premium/widgets/ad_banner_widget.dart';
import 'alarm_edit_screen.dart';
import 'alarm_ring_screen.dart';
import 'dawn_simulator_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'premium_screen.dart';

/// Écran d'accueil : liste des réveils, FAB ajout, entrée statistiques Premium.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<AlarmSettings>? _ringSubscription;
  String? _bedtime;
  String? _customBackgroundPath;
  bool _isPremium = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _loadSettings() async {
    final bedtime = await SettingsService.getBedtime();
    final path = await SettingsService.getCustomBackgroundPath();
    final premium = await FeatureFlags.isPremium;
    if (mounted) {
      setState(() {
        _bedtime = bedtime;
        _customBackgroundPath = path;
        _isPremium = premium;
      });
    }
  }

  /// Initialise les permissions, consentement RGPD, charge les réveils.
  Future<void> _init() async {
    try {
      if (mounted) {
        await PrivacyConsentService.showConsentIfNeeded(context);
        if (!mounted) return;
      }
      final ok = await PermissionsService.ensureAlarmPermissions();
      if (!mounted) {
        return;
      }
      if (!ok) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Activez les notifications et le réveil exact dans les paramètres pour que les réveils fonctionnent.',
            ),
            action: SnackBarAction(
              label: 'Paramètres',
              onPressed: () => PermissionsService.openSystemSettings(),
            ),
          ),
        );
      }
      await context.read<AlarmProvider>().load();
      if (!mounted) {
        return;
      }
      await _loadSettings();
      if (!mounted) {
        return;
      }
      final err = context.read<AlarmProvider>().lastError;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
      _ringSubscription = context.read<AlarmProvider>().ringStream.listen(_onAlarmRing);
    } catch (e, st) {
      AppLogger.error('HomeScreen._init failed', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur au chargement. Réessayez.')),
        );
      }
    }
  }

  /// Heure du coucher active : entre _bedtime (ex. 22:00) et 06:00.
  bool get _isBedtimeNow {
    if (_bedtime == null || _bedtime!.isEmpty) return false;
    final parts = _bedtime!.split(':');
    final startHour = int.tryParse(parts[0]) ?? 22;
    final startMin = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    final now = DateTime.now();
    final currentMin = now.hour * 60 + now.minute;
    final startMinOfDay = startHour * 60 + startMin;
    const endMinOfDay = 6 * 60; // 06:00
    if (startMinOfDay > endMinOfDay) {
      return currentMin >= startMinOfDay || currentMin < endMinOfDay;
    }
    return currentMin >= startMinOfDay && currentMin < endMinOfDay;
  }

  void _onAlarmRing(AlarmSettings settings) {
    if (!mounted) return;
    final mainId = AlarmSchedulerService.getMainIdIfDawnAlarm(settings.id);
    if (mainId != null) {
      final provider = context.read<AlarmProvider>();
      final alarm = provider.getAlarmByNativeId(mainId);
      final duration = alarm?.dawnSimulatorDurationMinutes ?? 20;
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (context) => DawnSimulatorScreen(
          durationMinutes: duration,
          dawnAlarmId: settings.id,
        ),
      ));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => AlarmRingScreen(settings: settings),
    ));
  }

  @override
  void dispose() {
    _ringSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('HomeScreen.build START');
    final background = _isPremium &&
            _customBackgroundPath != null &&
            File(_customBackgroundPath!).existsSync()
        ? BoxDecoration(
            image: DecorationImage(
              image: FileImage(File(_customBackgroundPath!)),
              fit: BoxFit.cover,
            ),
          )
        : BoxDecoration(color: Theme.of(context).colorScheme.surface);

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Container(decoration: background),
                SafeArea(
                  child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.screenPaddingH,
                      12,
                      AppTheme.screenPaddingH,
                      8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final w = MediaQuery.sizeOf(context).width;
                            final logoHeight = (w * 0.52).clamp(140.0, 240.0);
                            return Image.asset(
                              'assets/images/logo_bleu.png',
                              height: logoHeight,
                              fit: BoxFit.contain,
                              alignment: Alignment.centerLeft,
                              errorBuilder: (context, error, stackTrace) => Text(
                                'MeloClock',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w300,
                                  color: AppTheme.onSurface.withValues(alpha: 0.98),
                                  letterSpacing: -0.5,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Réveil musical',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: AppTheme.onSurfaceVariant,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            FutureBuilder<bool>(
                              future: FeatureFlags.isPremium,
                              builder: (context, snap) {
                                if (snap.data != true) return const SizedBox.shrink();
                                return IconButton(
                                  icon: Icon(Icons.mic_rounded, color: AppTheme.onSurfaceVariant, size: 28),
                                  onPressed: () {
                                    SoundFeedbackService.maybePlayClick();
                                    _openVoiceAlarm(context);
                                  },
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(AppTheme.minTouchTarget, AppTheme.minTouchTarget),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              key: const ValueKey('btn_settings_gear'),
                              tooltip: 'Paramètres',
                              icon: Icon(
                                Icons.settings_rounded,
                                color: AppTheme.onSurfaceVariant,
                                size: 28,
                              ),
                              style: IconButton.styleFrom(
                                minimumSize: const Size(AppTheme.minTouchTarget, AppTheme.minTouchTarget),
                              ),
                              onPressed: () async {
                                debugPrint('[MeloClock][GEAR] >>> onPressed ENTRÉE <<<');
                                AppLogger.verbose('HomeScreen.gear', 'onPressed entered');
                                try {
                                  if (!mounted) {
                                    debugPrint('[MeloClock][GEAR] ABORT: !mounted');
                                    return;
                                  }
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Ouverture des paramètres…'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                  SoundFeedbackService.maybePlayClick();
                                  debugPrint('[MeloClock][GEAR] avant Navigator.push');
                                  final nav = Navigator.of(context);
                                  debugPrint('[MeloClock][GEAR] Navigator obtenu, push...');
                                  await nav.push<void>(
                                    MaterialPageRoute<void>(
                                      builder: (context) {
                                        debugPrint('[MeloClock][GEAR] MaterialPageRoute.builder appelé');
                                        return const SettingsScreen();
                                      },
                                    ),
                                  );
                                  debugPrint('[MeloClock][GEAR] retour de SettingsScreen');
                                  if (mounted) await _loadSettings();
                                  debugPrint('[MeloClock][GEAR] onPressed sortie OK');
                                } catch (e, st) {
                                  debugPrint('[MeloClock][GEAR] EXCEPTION: $e');
                                  debugPrint('[MeloClock][GEAR] $st');
                                  AppLogger.error('HomeScreen.gear', e, st);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Erreur paramètres: $e'),
                                        duration: const Duration(seconds: 4),
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                            FutureBuilder<bool>(
                              future: FeatureFlags.isPremium,
                              builder: (context, snap) {
                                if (snap.data != true) return const SizedBox.shrink();
                                return IconButton(
                                  icon: Icon(
                                    Icons.bar_chart_rounded,
                                    color: AppTheme.onSurfaceVariant,
                                    size: 28,
                                  ),
                                  onPressed: () {
                                    SoundFeedbackService.maybePlayClick();
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (context) => const StatsScreen(),
                                      ),
                                    );
                                  },
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(AppTheme.minTouchTarget, AppTheme.minTouchTarget),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppTheme.screenPaddingH,
                      0,
                      AppTheme.screenPaddingH,
                      20,
                    ),
                    child: const DayInfoCard(),
                  ),
                ),
              Consumer<AlarmProvider>(
                builder: (context, provider, _) {
                  if (!provider.loaded) {
                    return const SliverFillRemaining(
                      child: Center(
                        child: SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  if (provider.alarms.isEmpty) {
                    return SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 80,
                              color: AppTheme.onSurfaceMuted.withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Aucun réveil',
                              style: TextStyle(
                                fontSize: 20,
                                color: AppTheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 32),
                              child: Text(
                                'Ajoutez un réveil pour commencer.',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: AppTheme.onSurfaceMuted,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPaddingH),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          try {
                            final len = provider.alarms.length;
                            if (len == 20 || index == 20) {
                              debugPrint('HomeScreen.SliverChildBuilderDelegate index=$index length=$len');
                            }
                            if (index >= len) {
                              return const SizedBox.shrink();
                            }
                            final alarm = provider.alarms[index];
                            return _AlarmTile(
                            key: ValueKey(alarm.id),
                            alarm: alarm,
                            onTap: () => _openEdit(context, alarm),
                            onToggle: (v) {
                              provider.setEnabled(alarm.id, v);
                              if (!v && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: const Text('Réactiver pour demain ?'),
                                    action: SnackBarAction(
                                      label: 'Réactiver',
                                      onPressed: () => provider.setEnabled(alarm.id, true),
                                    ),
                                  ),
                                );
                              }
                            },
                            onDismissed: () => _removeAlarmWithUndo(context, provider, alarm),
                            );
                          } catch (e, st) {
                            debugPrint('HomeScreen.SliverChildBuilderDelegate ERROR index=$index: $e');
                            debugPrint('$st');
                            return const SizedBox.shrink();
                          }
                        },
                        childCount: provider.alarms.length,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        if (_isBedtimeNow)
          Container(
            color: Colors.black54,
            child: SafeArea(
              child: Center(
                child: Text(
                  'Mode coucher',
                  style: TextStyle(color: Colors.white70, fontSize: 18),
                ),
              ),
            ),
          ),
      ],
        ),
      ),
    const AdBannerWidget(),
    ],
    ),
    floatingActionButton: Semantics(
        label: 'Ajouter un réveil',
        button: true,
        child: FloatingActionButton.extended(
          onPressed: () {
            SoundFeedbackService.maybePlayClick();
            _onAddAlarmPressed(context);
          },
          backgroundColor: AppTheme.primary,
          foregroundColor: const Color(0xFF1A1AFF),
          icon: const Icon(Icons.add_rounded, size: 26),
          label: const Text('Réveil', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }

  Future<void> _onAddAlarmPressed(BuildContext context) async {
    final premium = await FeatureFlags.isPremium;
    if (!context.mounted) return;
    final count = context.read<AlarmProvider>().alarms.length;
    if (!premium && count >= AppConstants.maxAlarmsFree) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Passez à MeloClock Premium pour plus de ${AppConstants.maxAlarmsFree} réveils.'),
          action: SnackBarAction(
            label: 'Voir',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumScreen())),
          ),
        ),
      );
      return;
    }
    _openEdit(context, null);
  }

  Future<void> _openEdit(BuildContext context, AlarmModel? alarm) async {
    final result = await Navigator.of(context).push<AlarmModel?>(
      MaterialPageRoute(builder: (context) => AlarmEditScreen(alarm: alarm)),
    );
    if (!context.mounted) return;
    if (result == null) return;
    if (!result.enabled) return;
    final target = nextTargetDateTime(result);
    if (target == null) return;
    final timeFormat = DateFormat('HH:mm');
    final String msg;
    if (result.smartWakeWindowMinutes > 0) {
      msg = 'Réveil programmé entre ${timeFormat.format(target.subtract(Duration(minutes: result.smartWakeWindowMinutes)))} et ${timeFormat.format(target)} (réveil optimal)';
    } else {
      final diff = target.difference(DateTime.now());
      final h = diff.inHours;
      final m = diff.inMinutes.remainder(60);
      msg = h > 0 ? 'L\'alarme sonnera dans ${h}h ${m}min' : 'L\'alarme sonnera dans ${m}min';
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openVoiceAlarm(BuildContext context) async {
    final result = await showVoiceAlarmDialog(context);
    if (!context.mounted || result == null) return;
    final provider = context.read<AlarmProvider>();
    final now = DateTime.now();
    final date = result.tomorrow ? now.add(const Duration(days: 1)) : now;
    final targetTime = DateTime(
      date.year,
      date.month,
      date.day,
      result.time.hour,
      result.time.minute,
    );
    final weekdays = result.tomorrow ? [date.weekday] : [1, 2, 3, 4, 5];
    final oneTimeDate = result.tomorrow ? date : null;
    final model = AlarmModel(
      id: const Uuid().v4(),
      nativeId: 0,
      label: 'Réveil',
      targetTime: targetTime,
      smartWakeWindowMinutes: 30,
      weekdays: weekdays,
      oneTimeDate: oneTimeDate,
    );
    try {
      await provider.addAlarm(model);
      if (!context.mounted) return;
      final added = provider.alarms.firstWhere((a) => a.id == model.id);
      _openEdit(context, added);
    } catch (e) {
      AppLogger.warning('_openVoiceAlarm addAlarm failed', e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de créer le réveil.')),
        );
      }
    }
  }

  /// Supprime le réveil et affiche une SnackBar avec annulation.
  void _removeAlarmWithUndo(BuildContext context, AlarmProvider provider, AlarmModel alarm) {
    provider.removeAlarm(alarm.id).then((_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Réveil supprimé'),
          action: SnackBarAction(
            label: 'Annuler',
            onPressed: () => provider.addAlarm(alarm),
          ),
        ),
      );
    }).catchError((e) {
      AppLogger.warning('_removeAlarmWithUndo failed', e);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur : ${e.toString()}')),
        );
      }
    });
  }
}

/// Tuile d'un réveil : glisser pour supprimer, tap pour éditer, switch pour activer/désactiver.
class _AlarmTile extends StatelessWidget {
  const _AlarmTile({
    super.key,
    required this.alarm,
    required this.onTap,
    required this.onToggle,
    required this.onDismissed,
  });

  final AlarmModel alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final timeFormat = DateFormat.Hm();
    final active = alarm.weekdays.length < 7
        ? _weekdayLabel(alarm.weekdays)
        : 'Tous les jours';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Dismissible(
        key: ValueKey(alarm.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onDismissed(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: AppTheme.destructive.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          ),
          child: const Icon(Icons.delete_outline_rounded, color: AppTheme.destructive, size: 28),
        ),
        child: Material(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Row(
                children: [
                  SizedBox(
                    height: AppTheme.minTouchTarget,
                    child: Switch.adaptive(
                      value: alarm.enabled,
                      onChanged: onToggle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          timeFormat.format(alarm.targetTime),
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w300,
                            color: alarm.enabled
                                ? AppTheme.onSurface
                                : AppTheme.onSurfaceVariant,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          alarm.label.isEmpty ? 'Réveil' : alarm.label,
                          style: TextStyle(
                            fontSize: 15,
                            color: AppTheme.onSurfaceVariant,
                          ),
                        ),
                        if (alarm.smartWakeWindowMinutes > 0) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Réveil optimal ${alarm.smartWakeWindowMinutes} min • $active',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(
                    width: AppTheme.minTouchTarget,
                    height: AppTheme.minTouchTarget,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.onSurfaceMuted,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _weekdayLabel(List<int> days) {
    const names = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    return days.map((d) => names[d - 1]).join(', ');
  }
}
