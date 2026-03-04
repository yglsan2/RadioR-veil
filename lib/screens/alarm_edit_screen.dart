import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../core/app_logger.dart';
import '../core/app_theme.dart';
import '../core/feature_flags.dart';
import '../core/privacy_consent_service.dart';
import '../models/alarm_model.dart';
import '../models/alarm_group.dart';
import 'barcode_scanner_screen.dart';
import 'composer_screen.dart';
import 'hum_to_ringtone_screen.dart';
import 'premium_screen.dart';
import '../services/sound_feedback_service.dart';
import '../models/ringtone_option.dart';
import '../providers/alarm_provider.dart';
import '../services/ringtone_preview_service.dart';
import '../services/ringtone_storage_service.dart';
import '../widgets/app_bar_logo.dart';
import '../widgets/wheel_time_picker.dart';

/// Écran de création / édition d'un réveil (réglage type réveil classique).
class AlarmEditScreen extends StatefulWidget {
  const AlarmEditScreen({super.key, this.alarm});

  final AlarmModel? alarm;

  @override
  State<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends State<AlarmEditScreen> {
  late TimeOfDay _time;
  late int _smartWakeMinutes;
  late String? _soundPath;
  late int _snoozeMinutes;
  late bool _snoozeEnabled;
  late int? _maxSnoozeCount;
  late bool _vibrate;
  late double _vibrationIntensity;
  late List<int>? _vibrationPattern;
  late bool _silentAlarm;
  late double _volume;
  late int _fadeSeconds;
  late List<int> _weekdays;
  late DateTime? _oneTimeDate;
  late DateTime? _recurrenceEndDate;
  late String? _groupId;
  late AlarmChallengeType _challengeType;
  late int _challengeShakeCount;
  late int _challengeWalkSteps;
  late String? _challengeBarcodeValue;
  late bool _dawnSimulatorEnabled;
  late int _dawnSimulatorDurationMinutes;
  late int _dawnSimulatorStartBeforeMinutes;
  late ProgressiveSoundPreset _progressiveSoundPreset;
  late double _startVolume;
  late bool _useLiveMidi;
  late TextEditingController _labelController;
  List<CustomRingtone> _customRingtones = [];
  bool _isPremium = false;

  bool get _isOneTime => _oneTimeDate != null;

  static bool _isSuggestedPath(String? path) {
    if (path == null) return true;
    return RingtoneOption.suggested.any((o) => o.assetPath == path);
  }

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.alarm?.label ?? '');
    FeatureFlags.isPremium.then((v) {
      if (!mounted) return;
      setState(() {
        _isPremium = v;
        if (!v) {
          _smartWakeMinutes = 0; // Gratuit = pas de Smart Wake
          if (!_isSuggestedPath(_soundPath) && !_customRingtones.any((r) => r.filePath == _soundPath)) {
            _soundPath = null;
          }
          _challengeType = AlarmChallengeType.none;
          _dawnSimulatorEnabled = false;
          _groupId = null;
          if (_progressiveSoundPreset != ProgressiveSoundPreset.normal) {
            _progressiveSoundPreset = ProgressiveSoundPreset.normal;
          }
        }
      });
    });
    if (widget.alarm != null) {
      final a = widget.alarm!;
      _time = TimeOfDay(hour: a.targetTime.hour, minute: a.targetTime.minute);
      _labelController.text = a.label;
      _smartWakeMinutes = a.smartWakeWindowMinutes;
      _soundPath = a.soundAssetPath;
      _snoozeMinutes = a.snoozeMinutes;
      _snoozeEnabled = a.snoozeEnabled;
      _maxSnoozeCount = a.maxSnoozeCount;
      _vibrate = a.vibrate;
      _vibrationIntensity = a.vibrationIntensity;
      _vibrationPattern = a.vibrationPattern;
      _silentAlarm = a.silentAlarm;
      _volume = a.volume;
      _fadeSeconds = a.fadeInSeconds;
      _weekdays = List.from(a.weekdays);
      _oneTimeDate = a.oneTimeDate;
      _recurrenceEndDate = a.recurrenceEndDate;
      _groupId = a.groupId;
      _challengeType = a.challengeType;
      _challengeShakeCount = a.challengeShakeCount;
      _challengeWalkSteps = a.challengeWalkSteps;
      _challengeBarcodeValue = a.challengeBarcodeValue;
      _dawnSimulatorEnabled = a.dawnSimulatorEnabled;
      _dawnSimulatorDurationMinutes = a.dawnSimulatorDurationMinutes;
      _dawnSimulatorStartBeforeMinutes = a.dawnSimulatorStartBeforeMinutes;
      _progressiveSoundPreset = a.progressiveSoundPreset;
      _startVolume = a.startVolume;
      _useLiveMidi = a.useLiveMidi;
    } else {
      _time = const TimeOfDay(hour: 7, minute: 0);
      _smartWakeMinutes = 30;
      _soundPath = null;
      _snoozeMinutes = 5;
      _snoozeEnabled = true;
      _maxSnoozeCount = null;
      _vibrate = true;
      _vibrationIntensity = 1.0;
      _vibrationPattern = null;
      _silentAlarm = false;
      _volume = 0.8;
      _fadeSeconds = 30;
      _weekdays = [1, 2, 3, 4, 5];
      _oneTimeDate = null;
      _recurrenceEndDate = null;
      _groupId = null;
      _challengeType = AlarmChallengeType.none;
      _challengeShakeCount = 5;
      _challengeWalkSteps = 10;
      _challengeBarcodeValue = null;
      _dawnSimulatorEnabled = false;
      _dawnSimulatorDurationMinutes = 20;
      _dawnSimulatorStartBeforeMinutes = 25;
      _progressiveSoundPreset = ProgressiveSoundPreset.normal;
      _startVolume = 0.0;
      _useLiveMidi = false;
    }
    _loadCustomRingtones();
    RingtonePreviewService.instance.currentPathNotifier.addListener(_onPreviewPathChanged);
  }

  void _onPreviewPathChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadCustomRingtones() async {
    try {
      final list = await RingtoneStorageService.getCustomRingtones();
      if (mounted) setState(() => _customRingtones = list);
    } catch (e, st) {
      AppLogger.error('AlarmEditScreen._loadCustomRingtones', e, st);
      if (mounted) setState(() => _customRingtones = []);
    }
  }

  @override
  void dispose() {
    RingtonePreviewService.instance.currentPathNotifier.removeListener(_onPreviewPathChanged);
    RingtonePreviewService.instance.stop();
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _importRingtone() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.path == null) return;
      final path = file.path!;
      final name = file.name;
      final label = name.length > 30 ? '${name.substring(0, 27)}...' : name;
      final newPath = await RingtoneStorageService.importRingtone(path, label);
      if (newPath != null && mounted) {
        await _loadCustomRingtones();
        setState(() => _soundPath = newPath);
        messenger?.showSnackBar(SnackBar(content: Text('Son ajouté : $label')));
      } else if (mounted) {
        messenger?.showSnackBar(
          const SnackBar(content: Text('Impossible d\'importer le fichier.')),
        );
      }
    } catch (e, st) {
      AppLogger.error('AlarmEditScreen._importRingtone', e, st);
      if (mounted) {
        messenger?.showSnackBar(
          const SnackBar(content: Text('Erreur lors de l\'import.')),
        );
      }
    }
  }

  Future<void> _confirmDelete() async {
    if (widget.alarm == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce réveil ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.destructive),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final provider = context.read<AlarmProvider>();
    try {
      await provider.removeAlarm(widget.alarm!.id);
      if (mounted) Navigator.of(context).pop();
    } catch (e, st) {
      AppLogger.error('AlarmEditScreen._confirmDelete', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de supprimer le réveil.')),
        );
      }
    }
  }

  Future<void> _save() async {
    SoundFeedbackService.maybePlayClick();
    if (!_isOneTime && _weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sélectionnez au moins un jour.')),
      );
      return;
    }
    if (_isOneTime && _oneTimeDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choisissez une date.')),
      );
      return;
    }
    if (_challengeType == AlarmChallengeType.barcode && (_challengeBarcodeValue == null || _challengeBarcodeValue!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scannez le code-barres à utiliser pour éteindre l\'alarme.')),
      );
      return;
    }
    final now = DateTime.now();
    final targetTime = DateTime(
      now.year,
      now.month,
      now.day,
      _time.hour,
      _time.minute,
    );
    final label = _labelController.text.trim();
    var weekdays = _isOneTime && _oneTimeDate != null
        ? [_oneTimeDate!.weekday]
        : List<int>.from(_weekdays);
    if (weekdays.isEmpty) weekdays = [DateTime.now().weekday];
    final smartWake = _isPremium ? _smartWakeMinutes : 0;
    // Gratuit : son par défaut, suggérés, ou une sonnerie personnalisée (ex. composée).
    final soundPath = _isPremium
        ? _soundPath
        : (_isSuggestedPath(_soundPath)
            ? _soundPath
            : (_customRingtones.any((r) => r.filePath == _soundPath) ? _soundPath : null));
    final model = AlarmModel(
      id: widget.alarm?.id ?? const Uuid().v4(),
      nativeId: widget.alarm?.nativeId ?? 0,
      label: label.isEmpty ? 'Réveil' : label,
      targetTime: targetTime,
      smartWakeWindowMinutes: smartWake,
      soundAssetPath: soundPath,
      enabled: widget.alarm?.enabled ?? true,
      snoozeMinutes: _snoozeMinutes,
      snoozeEnabled: _snoozeEnabled,
      maxSnoozeCount: _maxSnoozeCount,
      volume: _volume,
      fadeInSeconds: _fadeSeconds,
      vibrate: _vibrate,
      vibrationIntensity: _vibrationIntensity,
      vibrationPattern: _vibrationPattern,
      silentAlarm: _silentAlarm,
      weekdays: weekdays,
      oneTimeDate: _oneTimeDate,
      recurrenceEndDate: _recurrenceEndDate,
      challengeType: _isPremium ? _challengeType : AlarmChallengeType.none,
      challengeShakeCount: _challengeShakeCount,
      challengeWalkSteps: _challengeWalkSteps,
      challengeBarcodeValue: _isPremium ? _challengeBarcodeValue : null,
      dawnSimulatorEnabled: _isPremium && _dawnSimulatorEnabled,
      dawnSimulatorDurationMinutes: _dawnSimulatorDurationMinutes,
      dawnSimulatorStartBeforeMinutes: _dawnSimulatorStartBeforeMinutes,
      progressiveSoundPreset: _isPremium ? _progressiveSoundPreset : ProgressiveSoundPreset.normal,
      startVolume: _startVolume,
      useLiveMidi: _isPremium && _useLiveMidi,
      groupId: _isPremium ? _groupId : null,
    );
    final provider = context.read<AlarmProvider>();
    try {
      if (widget.alarm != null) {
        await provider.updateAlarm(model);
      } else {
        await provider.addAlarm(model);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Réveil enregistré'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) Navigator.of(context).pop(model);
      }
    } catch (e, st) {
      AppLogger.error('AlarmEditScreen._save', e, st);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Impossible d\'enregistrer. Réessayez.'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  /// Valeur affichée dans le SegmentedButton Smart Wake (doit être 0, 15, 30 ou 60).
  int get _smartWakeSegmentValue {
    const valid = [0, 15, 30, 60];
    if (valid.contains(_smartWakeMinutes)) return _smartWakeMinutes;
    return valid.reduce((a, b) => (_smartWakeMinutes - a).abs() <= (_smartWakeMinutes - b).abs() ? a : b);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AlarmProvider>();
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface),
        child: SafeArea(
          child: Column(
            children: [
              AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(AppTheme.minTouchTarget, AppTheme.minTouchTarget),
                  ),
                ),
                title: const AppBarLogo(),
                actions: [
                  TextButton(
                    onPressed: _save,
                    child: const Text('Enregistrer'),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPaddingH),
                  children: [
                    const SizedBox(height: 8),
                    WheelTimePicker(
                      key: ValueKey(widget.alarm?.id ?? 'new'),
                      time: _time,
                      onChanged: (t) => setState(() => _time = t),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _time,
                          );
                          if (picked != null) setState(() => _time = picked);
                        },
                        icon: const Icon(Icons.schedule_rounded, size: 20),
                        label: Text(
                          'Réveil à ${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _SectionTitle(title: 'Type'),
                    const SizedBox(height: 8),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Répétition')),
                        ButtonSegment(value: true, label: Text('Une fois')),
                      ],
                      selected: {_isOneTime},
                      onSelectionChanged: (s) => setState(() {
                        _oneTimeDate = s.first ? DateTime.now() : null;
                      }),
                      style: _segmentedStyle(),
                    ),
                    if (_isOneTime) ...[
                      const SizedBox(height: 12),
                      ListTile(
                        title: Text(
                          _oneTimeDate != null
                              ? '${_oneTimeDate!.day}/${_oneTimeDate!.month}/${_oneTimeDate!.year}'
                              : 'Choisir une date',
                          style: const TextStyle(color: AppTheme.onSurface),
                        ),
                        trailing: const Icon(Icons.calendar_today_rounded),
                        tileColor: AppTheme.surfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _oneTimeDate ?? DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                          );
                          if (date != null) setState(() => _oneTimeDate = date);
                        },
                      ),
                    ],
                    if (!_isOneTime) ...[
                      const SizedBox(height: 12),
                      _SectionTitle(title: 'Répétition'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _PresetChip(
                            label: 'Tous les jours',
                            selected: _weekdays.length == 7,
                            onTap: () => setState(() => _weekdays = [1, 2, 3, 4, 5, 6, 7]),
                          ),
                          _PresetChip(
                            label: 'Jours ouvrés',
                            selected: _weekdays.length == 5 && _weekdays.contains(1) && _weekdays.contains(5) && !_weekdays.contains(6),
                            onTap: () => setState(() => _weekdays = [1, 2, 3, 4, 5]),
                          ),
                          _PresetChip(
                            label: 'Week-end',
                            selected: _weekdays.length == 2 && _weekdays.contains(6) && _weekdays.contains(7),
                            onTap: () => setState(() => _weekdays = [6, 7]),
                          ),
                          _PresetChip(
                            label: 'Personnalisé',
                            selected: _weekdays.length != 7 && !(_weekdays.length == 5 && _weekdays.contains(1) && _weekdays.contains(5) && !_weekdays.contains(6)) && !(_weekdays.length == 2 && _weekdays.contains(6) && _weekdays.contains(7)),
                            onTap: () async {
                              final selected = await showDialog<List<int>>(
                                context: context,
                                builder: (ctx) => _WeekdayPickerDialog(weekdays: List.from(_weekdays)),
                              );
                              if (selected != null && selected.isNotEmpty && mounted) setState(() => _weekdays = selected);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _SectionTitle(title: 'Jours'),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(7, (i) {
                          final d = i + 1;
                          final selected = _weekdays.contains(d);
                          const labels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _weekdays.remove(d);
                                  if (_weekdays.isEmpty) _weekdays.add(d == 7 ? 6 : d + 1);
                                } else {
                                  _weekdays.add(d);
                                  _weekdays.sort();
                                }
                              });
                            },
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? AppTheme.primary.withValues(alpha: 0.35)
                                    : AppTheme.surfaceCard,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                labels[i],
                                style: TextStyle(
                                  color: selected ? AppTheme.primary : AppTheme.onSurfaceVariant,
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 14),
                      ListTile(
                        title: Text(
                          _recurrenceEndDate != null
                              ? 'Répéter jusqu\'au ${DateFormat('d MMMM yyyy', 'fr_FR').format(_recurrenceEndDate!)}'
                              : 'Répéter jusqu\'à une date (optionnel)',
                          style: TextStyle(fontSize: 15, color: AppTheme.onSurface),
                        ),
                        trailing: _recurrenceEndDate != null
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, color: AppTheme.onSurfaceMuted),
                                onPressed: () => setState(() => _recurrenceEndDate = null),
                              )
                            : const Icon(Icons.calendar_today_rounded, color: AppTheme.onSurfaceMuted),
                        tileColor: AppTheme.surfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _recurrenceEndDate ?? DateTime.now().add(const Duration(days: 30)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
                          );
                          if (date != null) setState(() => _recurrenceEndDate = date);
                        },
                      ),
                    ],
                    const SizedBox(height: 20),
                    _SectionTitle(title: 'Nom'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _labelController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Ex : Bureau, Week-end',
                      ),
                      style: const TextStyle(color: AppTheme.onSurface, fontSize: 16),
                    ),
                    if (_isPremium) ...[
                      const SizedBox(height: 20),
                      _SectionTitle(title: 'Groupe'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: _groupId,
                                isExpanded: true,
                                dropdownColor: AppTheme.surfaceCard,
                                hint: const Text('Aucun'),
                                items: [
                                  const DropdownMenuItem(value: null, child: Text('Aucun')),
                                  ...provider.groups.map((g) => DropdownMenuItem(
                                        value: g.id,
                                        child: Text(g.name),
                                      )),
                                ],
                                onChanged: (v) => setState(() => _groupId = v),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline),
                            onPressed: () async {
                              final name = await showDialog<String>(
                                context: context,
                                builder: (ctx) {
                                  final c = TextEditingController();
                                  return AlertDialog(
                                    title: const Text('Nouveau groupe'),
                                    content: TextField(
                                      controller: c,
                                      decoration: const InputDecoration(
                                        labelText: 'Nom du groupe',
                                      ),
                                      autofocus: true,
                                      onSubmitted: (v) => Navigator.pop(ctx, v),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text('Annuler'),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(ctx, c.text),
                                        child: const Text('Créer'),
                                      ),
                                    ],
                                  );
                                },
                              );
                              if (name != null && name.trim().isNotEmpty) {
                                final group = AlarmGroup(
                                  id: const Uuid().v4(),
                                  name: name.trim(),
                                );
                                await provider.addGroup(group);
                                if (mounted) setState(() => _groupId = group.id);
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    _SectionTitle(title: 'Sonnerie'),
                    const SizedBox(height: 8),
                    _SoundTile(
                      label: 'Son par défaut',
                      selected: _soundPath == null,
                      isPlaying: false,
                      onTap: () async {
                        setState(() => _soundPath = null);
                        await RingtonePreviewService.instance.stop();
                      },
                    ),
                    ...RingtoneOption.suggested
                        .where((o) => !o.isSystemDefault)
                        .map((opt) => Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: _SoundTile(
                                label: opt.label,
                                selected: opt.assetPath == _soundPath,
                                isPlaying: RingtonePreviewService.instance.currentPathNotifier.value == opt.assetPath,
                                onTap: () async {
                                  setState(() => _soundPath = opt.assetPath);
                                  try {
                                    await RingtonePreviewService.instance.play(opt.assetPath);
                                  } catch (_) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                                      const SnackBar(content: Text('Son introuvable. Ajoutez les fichiers dans assets/sounds/ (voir README).')),
                                    );
                                  }
                                },
                              ),
                            )),
                    // Sonneries personnalisées (composées ou importées) : visibles pour tous pour pouvoir sélectionner une composition.
                    ..._customRingtones.map((r) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: _SoundTile(
                            label: r.label,
                            selected: r.filePath == _soundPath,
                            isPlaying: RingtonePreviewService.instance.currentPathNotifier.value == r.filePath,
                            onTap: () async {
                              setState(() => _soundPath = r.filePath);
                              try {
                                await RingtonePreviewService.instance.play(r.filePath);
                              } catch (_) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                                  const SnackBar(content: Text('Impossible de lire ce fichier.')),
                                );
                              }
                            },
                          ),
                        )),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final path = await Navigator.of(context).push<String>(
                          MaterialPageRoute(builder: (_) => const ComposerScreen()),
                        );
                        if (path != null && mounted) {
                          await _loadCustomRingtones();
                          setState(() => _soundPath = path);
                        }
                      },
                      icon: const Icon(Icons.music_note_rounded, size: 22),
                      label: const Text('Composer une sonnerie'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final path = await Navigator.of(context).push<String>(
                          MaterialPageRoute(builder: (_) => const HumToRingtoneScreen()),
                        );
                        if (path != null && mounted) {
                          await _loadCustomRingtones();
                          setState(() => _soundPath = path);
                        }
                      },
                      icon: const Icon(Icons.mic_rounded, size: 22),
                      label: const Text('Fredonner une mélodie'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                    if (_isPremium) ...[
                      OutlinedButton.icon(
                        onPressed: _importRingtone,
                        icon: const Icon(Icons.add_rounded, size: 22),
                        label: const Text('Importer un son'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                    ],
                    if (_isPremium) ...[
                      const SizedBox(height: 16),
                      _OptionSwitch(
                        title: 'Réveil musical intelligent (MIDI)',
                        subtitle: 'Génération en temps réel, unique chaque matin (MeloClock Pro)',
                        value: _useLiveMidi,
                        onChanged: (v) => setState(() => _useLiveMidi = v),
                      ),
                    ],
                    const SizedBox(height: 24),
                    _SectionTitle(title: 'Options'),
                    const SizedBox(height: 8),
                    _OptionSwitch(
                      title: 'Snooze',
                      subtitle: 'Bouton pour repousser le réveil',
                      value: _snoozeEnabled,
                      onChanged: (v) => setState(() => _snoozeEnabled = v),
                    ),
                    if (_snoozeEnabled) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('Durée : ', style: TextStyle(fontSize: 14, color: AppTheme.onSurfaceVariant)),
                                SegmentedButton<int>(
                                  segments: const [
                                    ButtonSegment(value: 5, label: Text('5 min')),
                                    ButtonSegment(value: 10, label: Text('10 min')),
                                    ButtonSegment(value: 15, label: Text('15 min')),
                                  ],
                                  selected: {_snoozeMinutes},
                                  onSelectionChanged: (s) => setState(() => _snoozeMinutes = s.first),
                                  style: _segmentedStyle(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('Nombre max de snooze :', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                            const SizedBox(height: 4),
                            DropdownButton<int?>(
                              value: _maxSnoozeCount,
                              isExpanded: true,
                              dropdownColor: AppTheme.surfaceCard,
                              hint: const Text('Illimité'),
                              items: const [
                                DropdownMenuItem(value: null, child: Text('Illimité')),
                                DropdownMenuItem(value: 1, child: Text('1 fois')),
                                DropdownMenuItem(value: 2, child: Text('2 fois')),
                                DropdownMenuItem(value: 3, child: Text('3 fois')),
                                DropdownMenuItem(value: 5, child: Text('5 fois')),
                                DropdownMenuItem(value: 10, child: Text('10 fois')),
                              ],
                              onChanged: (v) => setState(() => _maxSnoozeCount = v),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _OptionSwitch(
                      title: 'Alarme silencieuse',
                      subtitle: 'Vibration seule, pas de son',
                      value: _silentAlarm,
                      onChanged: (v) => setState(() => _silentAlarm = v),
                    ),
                    const SizedBox(height: 12),
                    _OptionSwitch(
                      title: 'Vibration',
                      subtitle: 'Vibrer à la sonnerie',
                      value: _vibrate,
                      onChanged: (v) => setState(() => _vibrate = v),
                    ),
                    if (_vibrate) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Intensité', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                            Slider(
                              value: _vibrationIntensity,
                              onChanged: (v) {
                                SoundFeedbackService.maybePlaySlide();
                                setState(() => _vibrationIntensity = v);
                              },
                            ),
                            Text('Motif :', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                            Wrap(
                              spacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('Court'),
                                  selected: _vibrationPattern == null || _listEquals(_vibrationPattern, [0, 100]),
                                  onSelected: (_) => setState(() => _vibrationPattern = [0, 100]),
                                ),
                                ChoiceChip(
                                  label: const Text('Long'),
                                  selected: _listEquals(_vibrationPattern, [0, 500]),
                                  onSelected: (_) => setState(() => _vibrationPattern = [0, 500]),
                                ),
                                ChoiceChip(
                                  label: const Text('Double'),
                                  selected: _listEquals(_vibrationPattern, [0, 100, 50, 100]),
                                  onSelected: (_) => setState(() => _vibrationPattern = [0, 100, 50, 100]),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_isPremium) ...[
                      const SizedBox(height: 20),
                      _SectionTitle(title: 'Défi pour éteindre'),
                      Text(
                        'Pour être sûr d\'être bien réveillé, l\'alarme ne s\'éteint qu\'après le défi.',
                        style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 10),
                      DropdownButton<AlarmChallengeType>(
                      value: _challengeType,
                      isExpanded: true,
                      dropdownColor: AppTheme.surfaceCard,
                      items: const [
                        DropdownMenuItem(value: AlarmChallengeType.none, child: Text('Aucun')),
                        DropdownMenuItem(value: AlarmChallengeType.math, child: Text('Résoudre un calcul')),
                        DropdownMenuItem(value: AlarmChallengeType.shake, child: Text('Secouer le téléphone')),
                        DropdownMenuItem(value: AlarmChallengeType.walk, child: Text('Lever et marcher')),
                        DropdownMenuItem(value: AlarmChallengeType.barcode, child: Text('Scanner un code-barres')),
                      ],
                      onChanged: (v) => setState(() => _challengeType = v ?? AlarmChallengeType.none),
                    ),
                    if (_challengeType == AlarmChallengeType.shake) ...[
                      const SizedBox(height: 8),
                      Text('Nombre de secousses : $_challengeShakeCount', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                      Slider(
                        value: _challengeShakeCount.toDouble(),
                        min: 3,
                        max: 20,
                        divisions: 17,
                        onChanged: (v) {
                          SoundFeedbackService.maybePlaySlide();
                          setState(() => _challengeShakeCount = v.round());
                        },
                      ),
                    ],
                    if (_challengeType == AlarmChallengeType.walk) ...[
                      const SizedBox(height: 8),
                      Text('Nombre de pas (accéléromètre) : $_challengeWalkSteps', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                      Slider(
                        value: _challengeWalkSteps.toDouble(),
                        min: 5,
                        max: 30,
                        divisions: 25,
                        onChanged: (v) {
                          SoundFeedbackService.maybePlaySlide();
                          setState(() => _challengeWalkSteps = v.round());
                        },
                      ),
                    ],
                    if (_challengeType == AlarmChallengeType.barcode) ...[
                      const SizedBox(height: 8),
                      ListTile(
                        title: Text(
                          _challengeBarcodeValue != null ? 'Code enregistré' : 'Scanner le code (ex. salle de bain, café)',
                          style: const TextStyle(color: AppTheme.onSurface, fontSize: 14),
                        ),
                        trailing: const Icon(Icons.qr_code_scanner_rounded),
                        tileColor: AppTheme.surfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onTap: () async {
                          await PrivacyConsentService.showCameraExplanationIfNeeded(context);
                          if (!context.mounted) return;
                          final value = await Navigator.of(context).push<String>(
                            MaterialPageRoute(builder: (context) => const BarcodeScannerScreen()),
                          );
                          if (value != null && context.mounted) setState(() => _challengeBarcodeValue = value);
                        },
                      ),
                    ],
                    ],
                    if (_isPremium) ...[
                    const SizedBox(height: 20),
                    _SectionTitle(title: 'Simulateur d\'aube'),
                    Text(
                      'Lumière progressive avant le réveil (écran).',
                      style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    _OptionSwitch(
                      title: 'Activer le simulateur d\'aube',
                      subtitle: 'L\'écran s\'éclaircit progressivement avant l\'heure du réveil.',
                      value: _dawnSimulatorEnabled,
                      onChanged: (v) => setState(() => _dawnSimulatorEnabled = v),
                    ),
                    if (_dawnSimulatorEnabled) ...[
                      const SizedBox(height: 10),
                      Text('Durée de l\'aube : $_dawnSimulatorDurationMinutes min', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                      Slider(
                        value: _dawnSimulatorDurationMinutes.toDouble(),
                        min: 10,
                        max: 30,
                        divisions: 4,
                        onChanged: (v) {
                          SoundFeedbackService.maybePlaySlide();
                          setState(() => _dawnSimulatorDurationMinutes = v.round());
                        },
                      ),
                      Text('Démarrer avant l\'heure : $_dawnSimulatorStartBeforeMinutes min', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                      Slider(
                        value: _dawnSimulatorStartBeforeMinutes.toDouble(),
                        min: 15,
                        max: 30,
                        divisions: 3,
                        onChanged: (v) {
                          SoundFeedbackService.maybePlaySlide();
                          setState(() => _dawnSimulatorStartBeforeMinutes = v.round());
                        },
                      ),
                    ],
                    ],
                    const SizedBox(height: 20),
                    _SectionTitle(title: 'Sons progressifs'),
                    Text(
                      _isPremium
                          ? 'Montée du volume de la sonnerie.'
                          : 'Version gratuite : montée normale (MeloClock Premium pour doux/rapide/personnalisé).',
                      style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 10),
                    _isPremium
                        ? DropdownButton<ProgressiveSoundPreset>(
                            value: _progressiveSoundPreset,
                            isExpanded: true,
                            dropdownColor: AppTheme.surfaceCard,
                            items: const [
                              DropdownMenuItem(value: ProgressiveSoundPreset.gentle, child: Text('Doux (60 s)')),
                              DropdownMenuItem(value: ProgressiveSoundPreset.normal, child: Text('Normal (30 s)')),
                              DropdownMenuItem(value: ProgressiveSoundPreset.quick, child: Text('Rapide (10 s)')),
                              DropdownMenuItem(value: ProgressiveSoundPreset.custom, child: Text('Personnalisé')),
                            ],
                            onChanged: (v) => setState(() => _progressiveSoundPreset = v ?? ProgressiveSoundPreset.normal),
                          )
                        : Text('Normal (30 s)', style: TextStyle(fontSize: 15, color: AppTheme.onSurface)),
                    if (_isPremium && _progressiveSoundPreset == ProgressiveSoundPreset.custom) ...[
                      const SizedBox(height: 8),
                      Text('Durée du fade-in : $_fadeSeconds s', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                      Slider(
                        value: _fadeSeconds / 60.0,
                        min: 5 / 60,
                        max: 120 / 60,
                        onChanged: (v) {
                        SoundFeedbackService.maybePlaySlide();
                        setState(() => _fadeSeconds = (v * 60).round().clamp(5, 120));
                      },
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text('Volume de départ : ${(_startVolume * 100).round()} %', style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                    Slider(
                      value: _startVolume,
                      min: 0,
                      max: 0.3,
                      divisions: 6,
                      onChanged: (v) {
                      SoundFeedbackService.maybePlaySlide();
                      setState(() => _startVolume = v);
                    },
                    ),
                    const SizedBox(height: 20),
                    _SectionTitle(title: 'Volume final'),
                    Slider(
                      value: _volume,
                      onChanged: (v) {
                      SoundFeedbackService.maybePlaySlide();
                      setState(() => _volume = v);
                    },
                    ),
                    const SizedBox(height: 20),
                    if (_isPremium) ...[
                      _SectionTitle(title: 'Réveil optimal'),
                      Text(
                        'Réveil dans une fenêtre (sommeil léger)',
                        style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 0, label: Text('Off')),
                          ButtonSegment(value: 15, label: Text('15 min')),
                          ButtonSegment(value: 30, label: Text('30 min')),
                          ButtonSegment(value: 60, label: Text('60 min')),
                        ],
                        selected: {_smartWakeSegmentValue},
                        onSelectionChanged: (s) =>
                            setState(() => _smartWakeMinutes = s.first),
                        style: ButtonStyle(
                          padding: WidgetStateProperty.all(
                              const EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
                          backgroundColor: WidgetStateProperty.resolveWith((states) {
                            if (states.contains(WidgetState.selected)) {
                              return AppTheme.primary.withValues(alpha: 0.25);
                            }
                            return AppTheme.surfaceCard;
                          }),
                          foregroundColor: WidgetStateProperty.all(AppTheme.onSurface),
                        ),
                      ),
                    ] else ...[
                      _SectionTitle(title: 'Réveil optimal'),
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumScreen())),
                        child: Text(
                          'Réveil dans une fenêtre (sommeil léger) — réservé à MeloClock Premium.',
                          style: TextStyle(fontSize: 13, color: AppTheme.primary),
                        ),
                      ),
                    ],
                    if (widget.alarm != null) ...[
                      const SizedBox(height: 28),
                      Center(
                        child: TextButton.icon(
                          onPressed: _confirmDelete,
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 20, color: AppTheme.destructive),
                          label: Text(
                            'Supprimer le réveil',
                            style: TextStyle(color: AppTheme.destructive, fontSize: 14),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ButtonStyle _segmentedStyle() {
    return ButtonStyle(
      padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppTheme.primary.withValues(alpha: 0.25);
        return AppTheme.surfaceCard;
      }),
      foregroundColor: WidgetStateProperty.all(AppTheme.onSurface),
    );
  }

  static bool _listEquals(List<int>? a, List<int>? b) {
    if (a == b) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppTheme.onSurfaceMuted,
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label, style: TextStyle(fontSize: 13, color: selected ? AppTheme.onSurface : AppTheme.onSurfaceVariant)),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppTheme.primary.withValues(alpha: 0.25),
      checkmarkColor: AppTheme.primary,
    );
  }
}

class _OptionSwitch extends StatelessWidget {
  const _OptionSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppTheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SoundTile extends StatelessWidget {
  const _SoundTile({
    required this.label,
    required this.selected,
    required this.isPlaying,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: AppTheme.surfaceCard,
      leading: Icon(
        Icons.music_note_rounded,
        color: selected ? AppTheme.primary : AppTheme.onSurfaceVariant,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: AppTheme.onSurface,
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      trailing: isPlaying
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.volume_up_rounded, size: 20, color: AppTheme.primary),
                const SizedBox(width: 6),
                Text('Écoute...', style: TextStyle(fontSize: 12, color: AppTheme.primary)),
              ],
            )
          : (selected ? const Icon(Icons.check_rounded, color: AppTheme.primary) : null),
    );
  }
}

class _WeekdayPickerDialog extends StatefulWidget {
  const _WeekdayPickerDialog({required this.weekdays});
  final List<int> weekdays;

  @override
  State<_WeekdayPickerDialog> createState() => _WeekdayPickerDialogState();
}

class _WeekdayPickerDialogState extends State<_WeekdayPickerDialog> {
  late List<int> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List.from(widget.weekdays);
    if (_selected.isEmpty) _selected.add(DateTime.now().weekday);
  }

  void _toggle(int d) {
    setState(() {
      if (_selected.contains(d)) {
        _selected.remove(d);
        if (_selected.isEmpty) _selected.add(d == 7 ? 6 : d + 1);
      } else {
        _selected.add(d);
        _selected.sort();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
    return AlertDialog(
      title: const Text('Jours de répétition'),
      content: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(7, (i) {
          final d = i + 1;
          final on = _selected.contains(d);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => _toggle(d),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? AppTheme.primary.withValues(alpha: 0.3) : AppTheme.surfaceCard,
                  ),
                  alignment: Alignment.center,
                  child: Text(labels[i], style: TextStyle(fontWeight: on ? FontWeight.w600 : FontWeight.normal, color: on ? AppTheme.primary : AppTheme.onSurfaceVariant)),
                ),
              ),
            ],
          );
        }),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(context, _selected), child: const Text('OK')),
      ],
    );
  }
}
