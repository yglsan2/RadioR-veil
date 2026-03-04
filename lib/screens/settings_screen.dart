import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/app_logger.dart';
import '../core/app_theme.dart';
import '../core/feature_flags.dart';
import '../core/theme_notifier.dart';
import '../widgets/app_bar_logo.dart';
import '../services/geocoding_service.dart';
import '../services/settings_service.dart';
import '../services/sound_feedback_service.dart';
import 'appointments_screen.dart';
import 'premium_screen.dart';
import 'privacy_policy_screen.dart';

/// Écran des réglages : heure du coucher, fond d'écran personnalisé.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _bedtime;
  String? _customBackgroundPath;
  String? _birthDate;
  double? _weatherLat;
  double? _weatherLon;
  String? _weatherCityName;
  String? _destinationType;
  bool _loading = true;
  bool _isPremium = false;
  bool _soundFeedbackEnabled = false;
  bool _horoscopeEnabled = false;
  final _destinationController = TextEditingController();
  final _homeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    debugPrint('[MeloClock][SETTINGS] initState');
    AppLogger.verbose('SettingsScreen.initState', 'calling _load');
    _load();
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _homeController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    AppLogger.verbose('SettingsScreen._load', 'start');
    try {
      AppLogger.verbose('SettingsScreen._load', 'FeatureFlags.isPremium');
      final premium = await FeatureFlags.isPremium;
      AppLogger.verbose('SettingsScreen._load', 'getBedtime');
      final bedtime = await SettingsService.getBedtime();
      AppLogger.verbose('SettingsScreen._load', 'getCustomBackgroundPath');
      final path = await SettingsService.getCustomBackgroundPath();
      AppLogger.verbose('SettingsScreen._load', 'getBirthDate');
      final birth = await SettingsService.getBirthDate();
      AppLogger.verbose('SettingsScreen._load', 'getWeatherLat/Lon');
      final lat = await SettingsService.getWeatherLat();
      final lon = await SettingsService.getWeatherLon();
      AppLogger.verbose('SettingsScreen._load', 'getWeatherCityName');
      final cityName = await SettingsService.getWeatherCityName();
      AppLogger.verbose('SettingsScreen._load', 'getDestinationType/Address');
      final destType = await SettingsService.getDestinationType();
      final destAddr = await SettingsService.getDestinationAddress();
      final homeAddr = await SettingsService.getHomeAddress();
      AppLogger.verbose('SettingsScreen._load', 'getSoundFeedbackEnabled');
      final soundFeedback = await SettingsService.getSoundFeedbackEnabled();
      AppLogger.verbose('SettingsScreen._load', 'getHoroscopeEnabled');
      final horoscopeEnabled = await SettingsService.getHoroscopeEnabled();
      AppLogger.verbose('SettingsScreen._load', 'setState mounted=$mounted');
      if (mounted) {
        _destinationController.text = destAddr ?? '';
        _homeController.text = homeAddr ?? '';
        debugPrint('[MeloClock][SETTINGS] _load setState(_loading=false)');
        setState(() {
          _isPremium = premium;
          _bedtime = bedtime;
          _customBackgroundPath = path;
          _birthDate = birth;
          _weatherLat = lat;
          _weatherLon = lon;
          _weatherCityName = cityName;
          _destinationType = destType;
          _soundFeedbackEnabled = soundFeedback;
          _horoscopeEnabled = horoscopeEnabled;
          _loading = false;
        });
        AppLogger.verbose('SettingsScreen._load', 'setState done');
      }
    } catch (e, st) {
      AppLogger.error('SettingsScreen._load', e, st);
      if (mounted) {
        setState(() {
          _isPremium = false;
          _bedtime = null;
          _customBackgroundPath = null;
          _birthDate = null;
          _weatherLat = 48.8566;
          _weatherLon = 2.3522;
          _weatherCityName = null;
          _destinationType = null;
          _soundFeedbackEnabled = false;
          _horoscopeEnabled = false;
          _loading = false;
        });
      }
    } finally {
      AppLogger.verbose('SettingsScreen._load', 'exit');
    }
  }

  Future<void> _pickBirthDate() async {
    final initial = _birthDate != null ? DateTime.tryParse(_birthDate!) : DateTime(1990, 6, 15);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime(1990, 6, 15),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    final iso = DateFormat('yyyy-MM-dd').format(picked);
    await SettingsService.setBirthDate(iso);
    setState(() => _birthDate = iso);
  }

  Future<void> _resetWeatherToParis() async {
    await SettingsService.setWeatherLocationWithName(48.8566, 2.3522, 'Paris');
    if (mounted) {
      setState(() {
        _weatherLat = 48.8566;
        _weatherLon = 2.3522;
        _weatherCityName = 'Paris';
      });
    }
  }

  Future<void> _showCitySearchDialog() async {
    SoundFeedbackService.maybePlayClick();
    final selected = await showDialog<GeocodingResult>(
      context: context,
      builder: (context) => _CitySearchDialog(
        initialQuery: _weatherCityName,
      ),
    );
    if (selected == null || !mounted) return;
    await SettingsService.setWeatherLocationWithName(
      selected.latitude,
      selected.longitude,
      selected.displayLabel,
    );
    if (mounted) {
      setState(() {
        _weatherLat = selected.latitude;
        _weatherLon = selected.longitude;
        _weatherCityName = selected.displayLabel;
      });
    }
  }

  Future<void> _pickBedtime() async {
    final parts = _bedtime != null ? _bedtime!.split(':') : ['22', '0'];
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 22,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) {
      return;
    }
    final value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await SettingsService.setBedtime(value);
    setState(() => _bedtime = value);
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(source: ImageSource.gallery);
      if (xFile == null || !mounted) return;
      await SettingsService.setCustomBackgroundPath(xFile.path);
      if (mounted) setState(() => _customBackgroundPath = xFile.path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d\'ouvrir la galerie.')),
        );
      }
    }
  }

  Future<void> _clearBackground() async {
    await SettingsService.setCustomBackgroundPath(null);
    if (mounted) setState(() => _customBackgroundPath = null);
  }

  void _showAboutDialog(BuildContext context) {
    final logoHeight = (MediaQuery.sizeOf(context).width * 0.6).clamp(140.0, 200.0);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/logo_bleu.png',
                height: logoHeight,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const SizedBox(height: 0),
              ),
              const SizedBox(height: 16),
              Text(
                'MeloClock',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text('Version 1.0.0', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              const Text(
                'Créateur : DesertYGL\n\nLicence MIT — Vous êtes libre d\'utiliser, modifier et distribuer ce logiciel, y compris à des fins commerciales, sous réserve de conserver la notice de copyright et cette licence.',
                style: TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('[MeloClock][SETTINGS] build loading=$_loading');
    AppLogger.verbose('SettingsScreen.build', 'start loading=$_loading');
    try {
      return _buildBody(context);
    } catch (e, st) {
      debugPrint('[MeloClock][SETTINGS] build EXCEPTION: $e');
      debugPrint('[MeloClock][SETTINGS] $st');
      AppLogger.error('SettingsScreen.build', e, st);
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text('Paramètres'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text('Erreur affichage: $e', style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Retour'),
                ),
              ],
            ),
          ),
        ),
      );
    }
  }

  Widget _buildBody(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () async {
            SoundFeedbackService.maybePlayClick();
            await SettingsService.setDestinationAddress(
              _destinationController.text.trim().isEmpty
                  ? null
                  : _destinationController.text.trim(),
            );
            await SettingsService.setHomeAddress(
              _homeController.text.trim().isEmpty
                  ? null
                  : _homeController.text.trim(),
            );
            if (!context.mounted) return;
            Navigator.of(context).pop();
          },
        ),
        title: const AppBarLogo(),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPaddingH, vertical: 16),
                  children: [
                      _SectionTitle(title: 'Mode coucher'),
                      const SizedBox(height: 8),
                      ListTile(
                        title: Text(
                          _bedtime ?? 'Non défini',
                          style: const TextStyle(color: AppTheme.onSurface),
                        ),
                        subtitle: const Text(
                          'Entre cette heure et 6h00, l\'écran affichera un mode discret.',
                          style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                        ),
                        trailing: const Icon(Icons.access_time_rounded),
                        tileColor: AppTheme.surfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onTap: _pickBedtime,
                      ),
                      if (_bedtime != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: TextButton.icon(
                            onPressed: () async {
                              await SettingsService.setBedtime(null);
                              if (mounted) setState(() => _bedtime = null);
                            },
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            label: const Text('Désactiver'),
                          ),
                        ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Sons'),
                      const SizedBox(height: 8),
                      Container(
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
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Sons de boutons', style: TextStyle(color: AppTheme.onSurface)),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Clic doux sur les boutons, son de glissé sur les réglages.',
                                    style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _soundFeedbackEnabled,
                              onChanged: (v) async {
                                await SettingsService.setSoundFeedbackEnabled(v);
                                if (mounted) setState(() => _soundFeedbackEnabled = v);
                                if (v) SoundFeedbackService.maybePlayClick();
                              },
                            ),
                          ],
                        ),
                      ),
                      if (_isPremium) ...[
                        const SizedBox(height: 24),
                        _SectionTitle(title: 'Fond d\'écran'),
                      const SizedBox(height: 8),
                      if (_customBackgroundPath != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            height: 120,
                            width: double.infinity,
                            child: _customBackgroundPath != null &&
                                    File(_customBackgroundPath!).existsSync()
                                ? Image.file(
                                    File(_customBackgroundPath!),
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) => Container(
                                      height: 120,
                                      color: AppTheme.surfaceCard,
                                      child: const Center(
                                        child: Icon(Icons.broken_image_outlined, size: 48),
                                      ),
                                    ),
                                  )
                                : Container(
                                    height: 120,
                                    color: AppTheme.surfaceCard,
                                    child: const Center(
                                      child: Icon(Icons.broken_image_outlined, size: 48),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final maxW = constraints.maxWidth.isFinite
                              ? constraints.maxWidth
                              : 400.0;
                          return ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxW),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                FilledButton.icon(
                                  onPressed: _pickImage,
                                  icon: const Icon(Icons.image_rounded, size: 20),
                                  label: const Text('Choisir une image'),
                                ),
                                if (_customBackgroundPath != null)
                                  OutlinedButton.icon(
                                    onPressed: _clearBackground,
                                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                                    label: const Text('Supprimer'),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      ], // fin bloc Fond d'écran (Premium uniquement)
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Infos du jour'),
                      const SizedBox(height: 8),
                      ListTile(
                        title: Text(
                          _birthDate != null
                              ? DateFormat('d MMMM yyyy', 'fr_FR').format(DateTime.parse(_birthDate!))
                              : 'Date de naissance (horoscope)',
                          style: const TextStyle(color: AppTheme.onSurface),
                        ),
                        subtitle: const Text(
                          'Pour afficher l\'horoscope du jour selon votre signe.',
                          style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                        ),
                        trailing: const Icon(Icons.cake_rounded),
                        tileColor: AppTheme.surfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onTap: _pickBirthDate,
                      ),
                      if (_birthDate != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: TextButton.icon(
                            onPressed: () async {
                              await SettingsService.setBirthDate(null);
                              if (mounted) setState(() => _birthDate = null);
                            },
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            label: const Text('Supprimer'),
                          ),
                        ),
                      const SizedBox(height: 10),
                      Container(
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
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Afficher l\'horoscope du jour',
                                    style: TextStyle(color: AppTheme.onSurface),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _birthDate != null
                                        ? 'Petite touche fun sur la carte du jour (Amour, Santé, Travail).'
                                        : 'Renseignez une date de naissance ci-dessus pour l\'activer.',
                                    style: const TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _horoscopeEnabled,
                              onChanged: _birthDate != null
                                  ? (v) async {
                                      SoundFeedbackService.maybePlayClick();
                                      await SettingsService.setHoroscopeEnabled(v);
                                      if (mounted) setState(() => _horoscopeEnabled = v);
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Material(
                        color: AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          onTap: _showCitySearchDialog,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _weatherCityName != null && _weatherCityName!.isNotEmpty
                                            ? 'Météo : $_weatherCityName'
                                            : 'Météo : ${_weatherLat?.toStringAsFixed(2) ?? "—"}, ${_weatherLon?.toStringAsFixed(2) ?? "—"}',
                                        style: const TextStyle(color: AppTheme.onSurface, fontSize: 14),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Choisir une ville dans le monde pour la météo.',
                                        style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Flexible(
                                  fit: FlexFit.loose,
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      OutlinedButton(
                                        onPressed: () {
                                          SoundFeedbackService.maybePlayClick();
                                          _showCitySearchDialog();
                                        },
                                        child: const Text('Choisir'),
                                      ),
                                      OutlinedButton(
                                        onPressed: _resetWeatherToParis,
                                        child: const Text('Paris'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Temps de trajet'),
                      const SizedBox(height: 8),
                      Text(
                        'Destination (école, fac ou travail)',
                        style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 6),
                      DropdownButton<String>(
                        value: _destinationType == null ||
                                _destinationType!.isEmpty ||
                                !const ['school', 'university', 'work'].contains(_destinationType)
                            ? 'none'
                            : _destinationType!,
                        isExpanded: true,
                        dropdownColor: AppTheme.surfaceCard,
                        items: const [
                          DropdownMenuItem(value: 'none', child: Text('Aucun')),
                          DropdownMenuItem(value: 'school', child: Text('École')),
                          DropdownMenuItem(value: 'university', child: Text('Fac')),
                          DropdownMenuItem(value: 'work', child: Text('Travail')),
                        ],
                        onChanged: (v) async {
                          SoundFeedbackService.maybePlayClick();
                          final value = (v == null || v == 'none') ? null : v;
                          await SettingsService.setDestinationType(value);
                          if (mounted) setState(() => _destinationType = value);
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _destinationController,
                        decoration: const InputDecoration(
                          labelText: 'Adresse de destination',
                          hintText: 'Ex : 10 rue de la Paix, Paris',
                        ),
                        onSubmitted: (v) async {
                          await SettingsService.setDestinationAddress(v.trim().isEmpty ? null : v.trim());
                          if (mounted) setState(() {});
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _homeController,
                        decoration: const InputDecoration(
                          labelText: 'Adresse de départ (optionnel)',
                          hintText: 'Sinon : position actuelle',
                        ),
                        onSubmitted: (v) async {
                          await SettingsService.setHomeAddress(v.trim().isEmpty ? null : v.trim());
                          if (mounted) setState(() {});
                        },
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Rendez-vous'),
                      const SizedBox(height: 8),
                      ListTile(
                        title: const Text('Gérer les rendez-vous', style: TextStyle(color: AppTheme.onSurface)),
                        subtitle: const Text(
                          'Afficher le prochain sur l\'accueil.',
                          style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                        ),
                        trailing: const Icon(Icons.event_rounded),
                        tileColor: AppTheme.surfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const AppointmentsScreen()),
                          );
                        },
                      ),
                      if (_isPremium) ...[
                        const SizedBox(height: 24),
                        _SectionTitle(title: 'Apparence (mode pro)'),
                        const SizedBox(height: 8),
                        Consumer<ThemeNotifier>(
                          builder: (context, themeNotifier, _) => Container(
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
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text('Thème de l\'app', style: TextStyle(color: AppTheme.onSurface)),
                                      const SizedBox(height: 2),
                                      Text(
                                        AppTheme.labelForThemeId(themeNotifier.themeId),
                                        style: const TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  width: 130,
                                  child: DropdownButton<String>(
                                    value: themeNotifier.themeId,
                                    isExpanded: true,
                                    underline: const SizedBox(),
                                    dropdownColor: AppTheme.surfaceCard,
                                    items: [
                                      DropdownMenuItem(value: AppTheme.idNuitDouce, child: Text(AppTheme.labelForThemeId(AppTheme.idNuitDouce))),
                                      DropdownMenuItem(value: AppTheme.idBleuAurore, child: Text(AppTheme.labelForThemeId(AppTheme.idBleuAurore))),
                                      DropdownMenuItem(value: AppTheme.idClair, child: Text(AppTheme.labelForThemeId(AppTheme.idClair))),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) {
                                        SoundFeedbackService.maybePlayClick();
                                        themeNotifier.setThemeId(v);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'Données et confidentialité (RGPD)'),
                      const SizedBox(height: 8),
                      Semantics(
                        label: 'Politique de confidentialité. Vie privée, données, droits et accessibilité.',
                        button: true,
                        child: ListTile(
                          title: const Text('Politique de confidentialité', style: TextStyle(color: AppTheme.onSurface)),
                          subtitle: const Text(
                            'Vie privée, données, droits et accessibilité.',
                            style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                          ),
                          trailing: const Icon(Icons.privacy_tip_outlined),
                          tileColor: AppTheme.surfaceCard,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'À propos'),
                      const SizedBox(height: 8),
                      ListTile(
                        title: const Text('À propos', style: TextStyle(color: AppTheme.onSurface)),
                        subtitle: const Text(
                          'Créateur et licence.',
                          style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                        ),
                        trailing: const Icon(Icons.info_outline_rounded),
                        tileColor: AppTheme.surfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onTap: () => _showAboutDialog(context),
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(title: 'MeloClock Premium'),
                      const SizedBox(height: 8),
                      ListTile(
                        title: const Text('Passer à MeloClock Premium', style: TextStyle(color: AppTheme.onSurface)),
                        subtitle: const Text(
                          'Réveil MIDI intelligent, stats, puzzle, sans pub.',
                          style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 12),
                        ),
                        trailing: const Icon(Icons.workspace_premium_rounded),
                        tileColor: AppTheme.surfaceCard,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const PremiumScreen()),
                          );
                        },
                      ),
                  ],
                ),
              ),
      ),
    );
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

class _CitySearchDialog extends StatefulWidget {
  const _CitySearchDialog({this.initialQuery});

  final String? initialQuery;

  @override
  State<_CitySearchDialog> createState() => _CitySearchDialogState();
}

class _CitySearchDialogState extends State<_CitySearchDialog> {
  final _controller = TextEditingController();
  List<GeocodingResult> _results = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.isNotEmpty) {
      _controller.text = widget.initialQuery!;
      _search(widget.initialQuery!);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().length < 2) {
      setState(() => _results = []);
      return;
    }
    setState(() => _loading = true);
    final list = await GeocodingService.search(query);
    if (mounted) {
      setState(() {
        _results = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Choisir une ville'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                hintText: 'Ex : Tokyo, New York, Lyon…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              autofocus: true,
              onSubmitted: (q) => _search(q),
              onChanged: (q) {
                if (q.length >= 3) _search(q);
              },
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (_results.isEmpty && _controller.text.trim().length >= 2)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Aucune ville trouvée. Essayez un autre nom.',
                  style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  itemBuilder: (context, i) {
                    final r = _results[i];
                    return ListTile(
                      leading: const Icon(Icons.location_on_outlined, color: AppTheme.primary, size: 22),
                      title: Text(r.displayLabel, style: const TextStyle(color: AppTheme.onSurface, fontSize: 14)),
                      onTap: () {
                        SoundFeedbackService.maybePlayClick();
                        Navigator.of(context).pop(r);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            SoundFeedbackService.maybePlayClick();
            Navigator.of(context).pop();
          },
          child: const Text('Annuler'),
        ),
      ],
    );
  }
}
