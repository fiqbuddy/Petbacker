import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../providers/tracker_provider.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';

class SessionSummarySheet extends StatelessWidget {
  const SessionSummarySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SessionSummarySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<TrackerProvider>().session!;
    final distKm = session.totalDistanceMetres / 1000;
    final duration = session.duration;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
        child: ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                      color: AppColors.primaryLight, shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded,
                      color: AppColors.primaryDark, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Walk complete',
                      style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(DateFormat('dd MMM yyyy · HH:mm').format(session.startedAt),
                style: const TextStyle(
                    color: AppColors.textTertiary, fontSize: 13)),
            const SizedBox(height: 22),
            Row(
              children: [
                _InfoTile(
                    icon: Icons.straighten_rounded,
                    label: 'Distance',
                    value: distKm >= 1
                        ? '${distKm.toStringAsFixed(2)} km'
                        : '${session.totalDistanceMetres.toStringAsFixed(0)} m'),
                const SizedBox(width: 10),
                _InfoTile(
                    icon: Icons.timer_outlined,
                    label: 'Duration',
                    value: duration != null
                        ? FormatUtils.duration(duration)
                        : '—'),
                const SizedBox(width: 10),
                _InfoTile(
                    icon: Icons.place_outlined,
                    label: 'Markers',
                    value: '${session.markers.length}'),
              ],
            ),
            const SizedBox(height: 24),
            if (session.screenshotPath != null) ...[
              const Text('Map',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Image.file(File(session.screenshotPath!),
                    fit: BoxFit.cover),
              ),
              const SizedBox(height: 6),
              const Text('Saved to gallery',
                  style:
                      TextStyle(color: AppColors.textTertiary, fontSize: 12)),
            ],
            if (session.markers.isNotEmpty) ...[
              const SizedBox(height: 22),
              const Text('Waypoints',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 10),
              ...session.markers.map((m) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            color: AppColors.primary, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(m.label,
                              style: const TextStyle(
                                  fontSize: 13.5, fontWeight: FontWeight.w500)),
                        ),
                        Text(FormatUtils.timeWithSeconds(m.droppedAt),
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textTertiary)),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: AppColors.textPrimary)),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textTertiary)),
          ],
        ),
      ),
    );
  }
}
