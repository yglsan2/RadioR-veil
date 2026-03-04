import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../models/composer_note.dart';

/// Clavier type smartphone pour le compositeur : touches claires (Do, Ré, Mi…, durées, silence).
class ComposerKeypad extends StatelessWidget {
  const ComposerKeypad({
    super.key,
    required this.currentDuration,
    required this.currentOctave,
    required this.onDurationChanged,
    required this.onOctaveChanged,
    required this.onNotePressed,
    required this.onRestPressed,
  });

  final int currentDuration;
  final int currentOctave;
  final ValueChanged<int> onDurationChanged;
  final ValueChanged<int> onOctaveChanged;
  final ValueChanged<ComposerNote> onNotePressed;
  final VoidCallback onRestPressed;

  static const List<int> _durations = [4, 8, 16];
  static const List<String> _durationLabels = ['Noire', 'Croche', 'Double'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Durée', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Row(
          children: List.generate(_durations.length, (i) {
            final d = _durations[i];
            final selected = currentDuration == d;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Material(
                  color: selected ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onDurationChanged(d);
                    },
                    borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: Text(
                          _durationLabels[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            color: selected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 16),
        const Text('Octave', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _KeypadButton(
                label: '− Grave',
                onTap: () {
                  if (currentOctave > 1) {
                    HapticFeedback.lightImpact();
                    onOctaveChanged(currentOctave - 1);
                  }
                },
                enabled: currentOctave > 1,
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('$currentOctave', style: theme.textTheme.titleMedium),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KeypadButton(
                label: 'Aigu +',
                onTap: () {
                  if (currentOctave < 3) {
                    HapticFeedback.lightImpact();
                    onOctaveChanged(currentOctave + 1);
                  }
                },
                enabled: currentOctave < 3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Notes', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 4,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.4,
          children: [
            for (var i = 0; i < ComposerNote.noteNamesFr.length; i++)
              _KeypadButton(
                label: ComposerNote.noteNamesFr[i],
                onTap: () {
                  HapticFeedback.lightImpact();
                  onNotePressed(ComposerNote(
                    duration: currentDuration,
                    noteIndex: i,
                    octave: currentOctave,
                  ));
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
        _KeypadButton(
          label: 'Silence',
          onTap: () {
            HapticFeedback.lightImpact();
            onRestPressed();
          },
          isSecondary: true,
        ),
      ],
    );
  }
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.isSecondary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool isSecondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: isSecondary
          ? theme.colorScheme.surfaceContainerHigh
          : (enabled ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest),
      borderRadius: BorderRadius.circular(AppTheme.radiusButton),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppTheme.radiusButton),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: enabled
                  ? (isSecondary ? theme.colorScheme.onSurface : theme.colorScheme.onPrimaryContainer)
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
