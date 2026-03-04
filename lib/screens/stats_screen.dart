import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../premium/services/stats_service.dart';
import '../premium/models/alarm_event.dart';
import '../widgets/app_bar_logo.dart';

/// Écran des statistiques de réveil (Premium) : snooze moyen, suggestion, liste d'événements.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.screenPaddingH,
                    24,
                    AppTheme.screenPaddingH,
                    16,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(AppTheme.minTouchTarget, AppTheme.minTouchTarget),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const AppBarLogo(),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _loadStats(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: snapshot.hasError
                              ? Text(
                                  'Erreur',
                                  style: TextStyle(color: AppTheme.onSurfaceVariant),
                                )
                              : const SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                        ),
                      );
                    }
                    final data = snapshot.data!;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPaddingH),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _StatCard(
                            title: 'Snooze moyen',
                            value: data['avgSnooze'] != null
                                ? '${(data['avgSnooze'] as double).toStringAsFixed(1)} fois'
                                : '—',
                          ),
                          const SizedBox(height: 16),
                          ...(data['suggestions'] as List<String>?)
                                  ?.map((s) => Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _SuggestionCard(text: s),
                                      )) ??
                              [],
                          const SizedBox(height: 24),
                          Text(
                            'Réveils récents',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...(data['events'] as List<AlarmEvent>?)
                                  ?.take(20)
                                  .map((e) => _EventTile(event: e)) ??
                              [],
                          const SizedBox(height: 48),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _loadStats() async {
    final events = await StatsService.getRecentEvents();
    final avgSnooze = await StatsService.averageSnoozeCount();
    final suggestions = await StatsService.getSuggestions();
    return {
      'avgSnooze': avgSnooze,
      'suggestions': suggestions,
      'events': events,
    };
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 14, color: AppTheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppTheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: AppTheme.primary, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 14, color: AppTheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});

  final AlarmEvent event;

  @override
  Widget build(BuildContext context) {
    final time = '${event.occurredAt.hour.toString().padLeft(2, '0')}:${event.occurredAt.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor: AppTheme.surfaceCard,
        leading: Icon(Icons.alarm_rounded, color: AppTheme.onSurfaceVariant),
        title: Text(
          time,
          style: TextStyle(color: AppTheme.onSurface, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          event.snoozeCount > 0 ? 'Snooze: ${event.snoozeCount}' : 'Réveil arrêté',
          style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
