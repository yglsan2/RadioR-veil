import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/app_theme.dart';
import '../models/appointment_model.dart';
import '../services/appointments_service.dart';
import '../widgets/app_bar_logo.dart';

/// Liste des rendez-vous + ajout / édition / suppression.
class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  List<AppointmentModel> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await AppointmentsService.load();
    if (mounted) {
      setState(() {
        _list = list;
        _loading = false;
      });
    }
  }

  Future<void> _addOrEdit([AppointmentModel? existing]) async {
    final result = await showDialog<AppointmentModel>(
      context: context,
      builder: (context) => _AppointmentEditDialog(appointment: existing),
    );
    if (result == null || !mounted) {
      return;
    }
    final list = List<AppointmentModel>.from(_list);
    final i = list.indexWhere((e) => e.id == result.id);
    if (i >= 0) {
      list[i] = result;
    } else {
      list.add(result);
    }
    list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    try {
      await AppointmentsService.save(list);
      if (mounted) {
        setState(() => _list = list);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rendez-vous enregistré'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'enregistrer le rendez-vous.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _delete(AppointmentModel a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ce rendez-vous ?'),
        content: Text('« ${a.title} »'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final list = _list.where((e) => e.id != a.id).toList();
    try {
      await AppointmentsService.save(list);
      if (mounted) {
        setState(() => _list = list);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Rendez-vous supprimé'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible de supprimer.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface),
        child: SafeArea(
          child: Column(
            children: [
              AppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const AppBarLogo(),
                backgroundColor: Colors.transparent,
              ),
              if (_loading)
                const Expanded(child: Center(child: CircularProgressIndicator()))
              else if (_list.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.event_rounded, size: 64, color: AppTheme.onSurfaceMuted.withValues(alpha: 0.5)),
                        const SizedBox(height: 16),
                        Text(
                          'Aucun rendez-vous',
                          style: TextStyle(fontSize: 18, color: AppTheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Le prochain s\'affichera sur l\'accueil.',
                          style: TextStyle(fontSize: 14, color: AppTheme.onSurfaceMuted),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPaddingH, vertical: 8),
                    itemCount: _list.length,
                    itemBuilder: (context, index) {
                      final a = _list[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: AppTheme.surfaceCard,
                          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                          child: ListTile(
                            title: Text(a.title, style: const TextStyle(color: AppTheme.onSurface, fontWeight: FontWeight.w500)),
                            subtitle: Text(
                              DateFormat('EEEE d MMMM yyyy à HH:mm', 'fr_FR').format(a.dateTime),
                              style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.destructive),
                              onPressed: () => _delete(a),
                            ),
                            onTap: () => _addOrEdit(a),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEdit(),
        backgroundColor: AppTheme.primary,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

class _AppointmentEditDialog extends StatefulWidget {
  const _AppointmentEditDialog({this.appointment});

  final AppointmentModel? appointment;

  @override
  State<_AppointmentEditDialog> createState() => _AppointmentEditDialogState();
}

class _AppointmentEditDialogState extends State<_AppointmentEditDialog> {
  late TextEditingController _titleController;
  late DateTime _date;
  late TimeOfDay _time;

  @override
  void initState() {
    super.initState();
    if (widget.appointment != null) {
      final a = widget.appointment!;
      _titleController = TextEditingController(text: a.title);
      _date = a.dateTime;
      _time = TimeOfDay(hour: a.dateTime.hour, minute: a.dateTime.minute);
    } else {
      _titleController = TextEditingController();
      final now = DateTime.now();
      _date = now;
      _time = TimeOfDay(hour: now.hour, minute: now.minute);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Titre requis.')));
      return;
    }
    final dateTime = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    final id = widget.appointment?.id ?? const Uuid().v4();
    Navigator.pop(context, AppointmentModel(id: id, title: title, dateTime: dateTime));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.appointment == null ? 'Nouveau rendez-vous' : 'Modifier'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Titre',
                hintText: 'Ex : Dentiste, Réunion',
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            ListTile(
              title: Text(DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(_date)),
              trailing: const Icon(Icons.calendar_today_rounded),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
                );
                if (d != null) setState(() => _date = d);
              },
            ),
            ListTile(
              title: Text('${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}'),
              trailing: const Icon(Icons.access_time_rounded),
              onTap: () async {
                final t = await showTimePicker(context: context, initialTime: _time);
                if (t != null) setState(() => _time = t);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(onPressed: _save, child: const Text('Enregistrer')),
      ],
    );
  }
}
