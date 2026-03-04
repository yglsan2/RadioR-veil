import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/platform_check_stub.dart' if (dart.library.io) '../core/platform_check_io.dart' as platform;

/// Sélecteur d'heure type roue (réveil) : deux colonnes Heure / Minute.
///
/// Sur Linux/desktop, utilise un sélecteur par listes déroulantes pour éviter
/// les limites de ListWheelScrollView. Sur mobile, utilise la roue.
class WheelTimePicker extends StatelessWidget {
  const WheelTimePicker({
    super.key,
    required this.time,
    required this.onChanged,
  });

  final TimeOfDay time;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) {
    final useDropdown = platform.isLinuxPlatform;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: useDropdown
          ? _DesktopTimePicker(time: time, onChanged: onChanged)
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _WheelColumn(
                  itemCount: 24,
                  value: time.hour,
                  onChanged: (h) => onChanged(TimeOfDay(hour: h, minute: time.minute)),
                  formatter: (i) => i.toString().padLeft(2, '0'),
                  label: 'Heure',
                ),
                Text(
                  ':',
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w200,
                    color: AppTheme.onSurface.withValues(alpha: 0.9),
                  ),
                ),
                _WheelColumn(
                  itemCount: 60,
                  value: time.minute,
                  onChanged: (m) => onChanged(TimeOfDay(hour: time.hour, minute: m)),
                  formatter: (i) => i.toString().padLeft(2, '0'),
                  label: 'Min',
                ),
              ],
            ),
    );
  }
}

/// Sélecteur heure/minute par menus déroulants (desktop/Linux).
class _DesktopTimePicker extends StatelessWidget {
  const _DesktopTimePicker({required this.time, required this.onChanged});

  final TimeOfDay time;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        DropdownButton<int>(
          value: time.hour.clamp(0, 23),
          items: List.generate(24, (i) => DropdownMenuItem(value: i, child: Text('${i.toString().padLeft(2, '0')} h'))),
          onChanged: (h) {
            if (h != null) onChanged(TimeOfDay(hour: h, minute: time.minute));
          },
        ),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text(':', style: TextStyle(fontSize: 24))),
        DropdownButton<int>(
          value: time.minute.clamp(0, 59),
          items: List.generate(60, (i) => DropdownMenuItem(value: i, child: Text('${i.toString().padLeft(2, '0')} min'))),
          onChanged: (m) {
            if (m != null) onChanged(TimeOfDay(hour: time.hour, minute: m));
          },
        ),
      ],
    );
  }
}

class _WheelColumn extends StatefulWidget {
  const _WheelColumn({
    required this.itemCount,
    required this.value,
    required this.onChanged,
    required this.formatter,
    required this.label,
  });

  final int itemCount;
  final int value;
  final ValueChanged<int> onChanged;
  final String Function(int) formatter;
  final String label;

  @override
  State<_WheelColumn> createState() => _WheelColumnState();
}

class _WheelColumnState extends State<_WheelColumn> {
  late FixedExtentScrollController _controller;

  int get _childCount => widget.itemCount * 3;

  @override
  void initState() {
    super.initState();
    final initial = (widget.value + widget.itemCount).clamp(0, _childCount - 1);
    _controller = FixedExtentScrollController(initialItem: initial);
  }

  @override
  void didUpdateWidget(_WheelColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.hasClients) {
      final item = (widget.value + widget.itemCount).clamp(0, _childCount - 1);
      if (_controller.selectedItem != item) {
        _controller.jumpToItem(item);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.onSurfaceMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 140,
          width: 88,
          child: ListWheelScrollView.useDelegate(
            itemExtent: 52,
            diameterRatio: 1.4,
            perspective: 0.003,
            physics: const FixedExtentScrollPhysics(),
            squeeze: 0.8,
            onSelectedItemChanged: (index) {
              final v = index % widget.itemCount;
              if (v != widget.value) widget.onChanged(v);
            },
            controller: _controller,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: _childCount,
              builder: (context, index) {
                try {
                  if (index < 0 || index >= _childCount) {
                    debugPrint('WheelTimePicker builder index=$index _childCount=$_childCount');
                    return const SizedBox.shrink();
                  }
                  final v = index % widget.itemCount;
                final isSelected = v == widget.value;
                return GestureDetector(
                  onTap: () {
                    if (v != widget.value) {
                      final itemIndex = (v + widget.itemCount).clamp(0, _childCount - 1);
                      if (_controller.hasClients) {
                        _controller.jumpToItem(itemIndex);
                      }
                      widget.onChanged(v);
                    }
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Center(
                    child: Text(
                      widget.formatter(v),
                      style: TextStyle(
                        fontSize: isSelected ? 38 : 28,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected
                            ? AppTheme.onSurface
                            : AppTheme.onSurface.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                );
                } catch (e, st) {
                  debugPrint('WheelTimePicker builder ERROR index=$index: $e');
                  debugPrint('$st');
                  return const SizedBox.shrink();
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}
