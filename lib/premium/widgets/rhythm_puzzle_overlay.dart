import 'package:flutter/material.dart';
import '../services/rhythm_puzzle_service.dart';
import '../../core/app_theme.dart';

/// Overlay pour débloquer le réveil en tapant le rythme (Premium).
class RhythmPuzzleOverlay extends StatefulWidget {
  const RhythmPuzzleOverlay({
    super.key,
    required this.puzzle,
    required this.onSuccess,
    this.onSkip,
  });

  final RhythmPuzzleService puzzle;
  final VoidCallback onSuccess;
  final VoidCallback? onSkip;

  @override
  State<RhythmPuzzleOverlay> createState() => _RhythmPuzzleOverlayState();
}

class _RhythmPuzzleOverlayState extends State<RhythmPuzzleOverlay> {
  bool _success = false;

  void _onTap() {
    if (_success) return;
    final ok = widget.puzzle.tap();
    setState(() {});
    if (ok) {
      _success = true;
      widget.onSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Tape le rythme pour arrêter',
                  style: TextStyle(fontSize: 18, color: AppTheme.onSurface),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    RhythmPuzzleService.beatCount,
                    (i) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Container(
                        width: AppTheme.minTouchTarget,
                        height: AppTheme.minTouchTarget,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < widget.puzzle.tapsCount
                              ? AppTheme.primary
                              : AppTheme.onSurfaceMuted.withValues(alpha: 0.3),
                        ),
                        child: i < widget.puzzle.tapsCount
                            ? const Icon(Icons.music_note, color: Color(0xFF1A1A1A))
                            : null,
                      ),
                    ),
                  ),
                ),
                if (widget.onSkip != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TextButton(
                      onPressed: widget.onSkip,
                      child: Text('Passer', style: TextStyle(color: AppTheme.onSurfaceVariant)),
                    ),
                  ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 28),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    ),
                    child: Text(
                      _success ? 'OK !' : 'Tape ici (${widget.puzzle.tapsCount}/${RhythmPuzzleService.beatCount})',
                      style: TextStyle(
                        fontSize: 20,
                        color: AppTheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
