import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/recording_session.dart';
import '../providers/tracker_provider.dart';
import '../theme/app_theme.dart';

class StatsOverlay extends StatefulWidget {
  const StatsOverlay({super.key});

  @override
  State<StatsOverlay> createState() => _StatsOverlayState();
}

class _StatsOverlayState extends State<StatsOverlay> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracker = context.watch<TrackerProvider>();

    if (tracker.session == null || tracker.status == SessionStatus.idle) {
      return const SizedBox.shrink();
    }

    final accuracyColor = switch (tracker.accuracyLevel) {
      AccuracyLevel.good => AppColors.success,
      AccuracyLevel.fair => AppColors.warning,
      AccuracyLevel.poor => AppColors.danger,
      AccuracyLevel.unknown => AppColors.textTertiary,
    };

    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Stat(
                icon: Icons.timer_rounded,
                value: tracker.formattedDuration,
                label: 'Time'),
            _Divider(),
            _Stat(
                icon: Icons.straighten_rounded,
                value: tracker.formattedDistance,
                label: 'Distance'),
            _Divider(),
            _Stat(
                icon: Icons.location_on_rounded,
                value: '${tracker.recordedPointCount}',
                label: 'Points'),
            _Divider(),
            _Stat(
              icon: Icons.gps_fixed_rounded,
              value: tracker.accuracyLabel,
              label: 'GPS',
              color: accuracyColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 28, color: AppColors.border);
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _Stat({
    required this.icon,
    required this.value,
    required this.label,
    this.color = AppColors.primaryDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 17),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 1),
        Text(label,
            style:
                const TextStyle(color: AppColors.textTertiary, fontSize: 10)),
      ],
    );
  }
}
