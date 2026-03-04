import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/app_logger.dart';
import '../core/app_theme.dart';
import '../core/feature_flags.dart';
import '../models/appointment_model.dart';
import '../screens/premium_screen.dart';
import '../services/weather_service.dart';
import '../models/horoscope_day.dart';
import '../services/horoscope_service.dart';
import '../services/philosophy_quote_service.dart';
import '../services/settings_service.dart';
import '../services/travel_service.dart';
import '../services/appointments_service.dart';

/// Carte « Infos du jour » : date, heure, météo, horoscope, citation philosophique.
class DayInfoCard extends StatefulWidget {
  const DayInfoCard({super.key});

  @override
  State<DayInfoCard> createState() => _DayInfoCardState();
}

class _DayInfoCardState extends State<DayInfoCard> {
  WeatherResult? _weather;
  String? _weatherCityName;
  HoroscopeDay? _horoscopeDay;
  String? _signLabel;
  bool _horoscopeEnabled = false;
  TravelResult? _travel;
  AppointmentModel? _nextAppointment;
  Timer? _timeTimer;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _load();
    _timeTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  /// Charge météo, horoscope, trajet et prochain rendez-vous pour l'affichage.
  Future<void> _load() async {
    AppLogger.verbose('DayInfoCard._load', 'start');
    try {
      AppLogger.verbose('DayInfoCard._load', 'WeatherService.fetchCurrent');
      final weather = await WeatherService.fetchCurrent();
      AppLogger.verbose('DayInfoCard._load', 'getWeatherCityName');
      final cityName = await SettingsService.getWeatherCityName();
      AppLogger.verbose('DayInfoCard._load', 'getBirthDate');
      final birthIso = await SettingsService.getBirthDate();
      AppLogger.verbose('DayInfoCard._load', 'getSignLabelFromSettings');
      final signLabel = await HoroscopeService.getSignLabelFromSettings();
      AppLogger.verbose('DayInfoCard._load', 'getLocalHoroscopeDay');
      final horoscopeDay = HoroscopeService.getLocalHoroscopeDay(birthIso);
      AppLogger.verbose('DayInfoCard._load', 'getHoroscopeEnabled');
      final horoscopeEnabled = await SettingsService.getHoroscopeEnabled();
      AppLogger.verbose('DayInfoCard._load', 'TravelService.getTravelTime');
      final travel = await TravelService.getTravelTime();
      AppLogger.verbose('DayInfoCard._load', 'AppointmentsService.getNext');
      final next = await AppointmentsService.getNext();
      AppLogger.verbose('DayInfoCard._load', 'setState mounted=$mounted');
      if (mounted) {
        setState(() {
          _weather = weather;
          _weatherCityName = cityName;
          _horoscopeDay = horoscopeDay;
          _signLabel = signLabel;
          _horoscopeEnabled = horoscopeEnabled;
          _travel = travel;
          _nextAppointment = next;
          _loadFailed = false;
        });
        AppLogger.verbose('DayInfoCard._load', 'setState done');
      }
    } catch (e, st) {
      AppLogger.error('DayInfoCard._load failed', e, st);
      if (mounted) {
        setState(() => _loadFailed = true);
      }
    } finally {
      AppLogger.verbose('DayInfoCard._load', 'exit');
    }
  }

  @override
  void dispose() {
    _timeTimer?.cancel();
    super.dispose();
  }

  /// Bloc horoscope discret : fond doux, bords arrondis, ton fun et agréable.
  Widget _buildHoroscopeBlock() {
    final day = _horoscopeDay!;
    final sign = _signLabel!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.primary.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: AppTheme.primary.withValues(alpha: 0.9),
              ),
              const SizedBox(width: 8),
              Text(
                'Du jour · $sign',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.onSurfaceMuted,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            day.themeIntro,
            style: TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: AppTheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          _horoscopeLine(Icons.favorite_rounded, 'Amour', day.love),
          const SizedBox(height: 8),
          _horoscopeLine(Icons.health_and_safety_rounded, 'Santé', day.health),
          const SizedBox(height: 8),
          _horoscopeLine(Icons.work_rounded, 'Travail', day.work),
        ],
      ),
    );
  }

  Widget _horoscopeLine(IconData icon, String label, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.primary.withValues(alpha: 0.7)),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.onSurface,
                height: 1.38,
              ),
              children: [
                TextSpan(
                  text: '$label — ',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: AppTheme.onSurfaceMuted,
                  ),
                ),
                TextSpan(text: text),
              ],
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(now);
    final timeStr = DateFormat('HH:mm').format(now);
    final quote = PhilosophyQuoteService.quoteOfTheDay(now);

    return FutureBuilder<bool>(
      future: FeatureFlags.isPremium,
      builder: (context, snap) {
        final isPremium = snap.data ?? false;
        if (!isPremium) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            ),
            child: InkWell(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumScreen())),
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 24, color: AppTheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Débloquez la carte du jour : météo, horoscope, citation — MeloClock Premium',
                        style: TextStyle(fontSize: 14, color: AppTheme.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dateStr,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          timeStr,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w300,
                            color: AppTheme.onSurface,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isPremium && _weather != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _weatherIcon(_weather!.weatherCode),
                      color: AppTheme.primary,
                      size: 32,
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _weatherCityName != null && _weatherCityName!.isNotEmpty
                              ? '$_weatherCityName · ${_weather!.temperatureCelsius.round()}°C'
                              : '${_weather!.temperatureCelsius.round()}°C',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.onSurface,
                          ),
                        ),
                        Text(
                          _weather!.description,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
          if (isPremium && _travel != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(Icons.directions_car_rounded, size: 20, color: AppTheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Trajet (${_travel!.destinationLabel}) : ~${_travel!.durationMinutes} min',
                  style: TextStyle(fontSize: 13, color: AppTheme.onSurface),
                ),
              ],
            ),
          ],
          if (isPremium && _nextAppointment != null) ...[
            const SizedBox(height: 14),
            Text(
              'Prochain rendez-vous',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSurfaceMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_nextAppointment!.title} — ${DateFormat('EEEE d MMMM à HH:mm', 'fr_FR').format(_nextAppointment!.dateTime)}',
              style: TextStyle(fontSize: 13, color: AppTheme.onSurface, height: 1.35),
            ),
          ],
          if (isPremium && _horoscopeEnabled && _signLabel != null && _horoscopeDay != null) ...[
            const SizedBox(height: 12),
            _buildHoroscopeBlock(),
          ],
          const SizedBox(height: 14),
          Text(
            'Citation du jour',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '« $quote »',
            style: TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: AppTheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          if (_loadFailed) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => _load(),
              icon: const Icon(Icons.refresh_rounded, size: 18, color: AppTheme.primary),
              label: Text('Réessayer', style: TextStyle(color: AppTheme.primary, fontSize: 13)),
            ),
          ],
        ],
            ),
          ),
        );
      },
    );
  }

  IconData _weatherIcon(int code) {
    if (code == 0 || code == 1) return Icons.wb_sunny_rounded;
    if (code == 2 || code == 3) return Icons.cloud_rounded;
    if (code >= 45 && code <= 48) return Icons.cloud_rounded;
    if (code >= 51 && code <= 67) return Icons.water_drop_rounded;
    if (code >= 71 && code <= 86) return Icons.ac_unit_rounded;
    if (code >= 95 && code <= 99) return Icons.flash_on_rounded;
    return Icons.wb_cloudy_rounded;
  }
}
