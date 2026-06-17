import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/recording_session.dart';
import '../providers/tracker_provider.dart';
import '../theme/app_theme.dart';
import 'add_marker_sheet.dart';

class TrackerControls extends StatelessWidget {
  const TrackerControls({super.key});

  @override
  Widget build(BuildContext context) {
    final tracker = context.watch<TrackerProvider>();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (tracker.isRecording) ...[
          _ControlButton(
            icon: Icons.add_location_alt_rounded,
            label: 'Marker',
            background: Colors.white,
            foreground: AppColors.primaryDark,
            heroTag: 'btn_marker',
            onPressed: () async {
              final result =
                  await AddMarkerSheet.show(context, tracker.markerCount + 1);
              if (result != null && context.mounted) {
                await tracker.dropMarker(result);
              }
            },
          ),
          const SizedBox(height: 14),
          _ControlButton(
            icon: Icons.stop_rounded,
            label: 'Stop',
            background: AppColors.danger,
            foreground: Colors.white,
            heroTag: 'btn_stop',
            onPressed: tracker.stopRecording,
          ),
        ],
        if (tracker.status == SessionStatus.idle)
          _ControlButton(
            icon: Icons.play_arrow_rounded,
            label: 'Start',
            background: AppColors.primary,
            foreground: Colors.white,
            heroTag: 'btn_start',
            onPressed: tracker.startRecording,
          ),
        if (tracker.isStopped)
          _ControlButton(
            icon: Icons.refresh_rounded,
            label: 'New',
            background: AppColors.accent,
            foreground: Colors.white,
            heroTag: 'btn_new',
            onPressed: tracker.reset,
          ),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;
  final String heroTag;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
    required this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      elevation: 0,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: [
              BoxShadow(
                color: background.withOpacity(0.35),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: foreground, size: 20),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
