import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/recording_session.dart';
import '../models/track_marker.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'map_photo_view_screen.dart';

class HistoryDetailScreen extends StatelessWidget {
  final RecordingSession session;
  const HistoryDetailScreen({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final distKm = session.totalDistanceMetres / 1000;
    final duration = session.duration;
    final hasScreenshot = session.screenshotPath != null &&
        File(session.screenshotPath!).existsSync();

    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: hasScreenshot ? 300 : 180,
            pinned: true,
            stretch: true,
            backgroundColor: AppColors.primary,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: _CircleIconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
            ),
            actions: [
              if (hasScreenshot)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: _CircleIconButton(
                    icon: Icons.fullscreen_rounded,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MapPhotoViewScreen(
                          imagePath: session.screenshotPath!,
                          title: DateFormat('dd MMM yyyy · HH:mm')
                              .format(session.startedAt),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: hasScreenshot
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(File(session.screenshotPath!),
                            fit: BoxFit.cover),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.35),
                                Colors.transparent,
                                Colors.transparent,
                                Colors.black.withOpacity(0.15),
                              ],
                              stops: const [0.0, 0.25, 0.7, 1.0],
                            ),
                          ),
                        ),
                      ],
                    )
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primary, AppColors.primaryDark],
                        ),
                      ),
                      child: const Center(
                        child: Icon(Icons.map_outlined,
                            size: 64, color: Colors.white70),
                      ),
                    ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.calendar_today_rounded,
                            size: 16, color: AppColors.primaryDark),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        DateFormat('EEEE, dd MMM yyyy')
                            .format(session.startedAt),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '· ${DateFormat('HH:mm').format(session.startedAt)}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      _GradientStat(
                        icon: Icons.straighten_rounded,
                        value: distKm >= 1
                            ? distKm.toStringAsFixed(2)
                            : session.totalDistanceMetres.toStringAsFixed(0),
                        unit: distKm >= 1 ? 'km' : 'm',
                        label: 'Distance',
                        colors: const [Color(0xFF9A87B7), Color(0xFF7A6796)],
                      ),
                      const SizedBox(width: 12),
                      _GradientStat(
                        icon: Icons.timer_rounded,
                        value: duration != null
                            ? FormatUtils.durationValue(duration)
                            : '—',
                        unit: duration != null
                            ? FormatUtils.durationUnit(duration)
                            : '',
                        label: 'Duration',
                        colors: const [Color(0xFFFFB13F), Color(0xFFE8932A)],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _GradientStat(
                        icon: Icons.speed_rounded,
                        value: duration != null && duration.inSeconds > 0
                            ? ((session.totalDistanceMetres /
                                        duration.inSeconds) *
                                    3.6)
                                .toStringAsFixed(1)
                            : '—',
                        unit: 'km/h',
                        label: 'Avg Speed',
                        colors: const [Color(0xFF4CAF82), Color(0xFF3B9067)],
                      ),
                      const SizedBox(width: 12),
                      _GradientStat(
                        icon: Icons.location_on_rounded,
                        value: '${session.markers.length}',
                        unit: '',
                        label: 'Markers',
                        colors: const [Color(0xFFE2685C), Color(0xFFC2473B)],
                      ),
                    ],
                  ),
                  if (session.markers.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const _SectionHeader(
                        icon: Icons.flag_rounded, title: 'Waypoints'),
                    const SizedBox(height: 12),
                    ...session.markers.map((m) => _WaypointTile(marker: m)),
                  ],
                  if (session.path.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    const _SectionHeader(
                        icon: Icons.route_rounded, title: 'Route'),
                    const SizedBox(height: 12),
                    _RouteTimeline(
                      startLat: session.path.first.latitude,
                      startLon: session.path.first.longitude,
                      startTime: session.startedAt,
                      endLat: session.path.last.latitude,
                      endLon: session.path.last.longitude,
                      endTime: session.stoppedAt ?? session.startedAt,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.3),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
      ],
    );
  }
}

class _GradientStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String unit;
  final String label;
  final List<Color> colors;

  const _GradientStat({
    required this.icon,
    required this.value,
    required this.unit,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: [
            BoxShadow(
              color: colors.first.withOpacity(0.35),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                if (unit.isNotEmpty) ...[
                  const SizedBox(width: 3),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(unit,
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.85))),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontSize: 11.5, color: Colors.white.withOpacity(0.85))),
          ],
        ),
      ),
    );
  }
}

class _WaypointTile extends StatelessWidget {
  final TrackMarker marker;
  const _WaypointTile({required this.marker});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (marker.photoPath != null && File(marker.photoPath!).existsSync())
            Image.file(File(marker.photoPath!),
                height: 140, width: double.infinity, fit: BoxFit.cover),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.location_on_rounded,
                          color: AppColors.primary, size: 16),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(marker.label,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                    Text(FormatUtils.timeWithSeconds(marker.droppedAt),
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textTertiary)),
                  ],
                ),
                if (marker.address != null) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 30),
                    child: Text(marker.address!,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ),
                ],
                if (marker.note != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notes_rounded,
                            size: 14, color: AppColors.accent),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(marker.note!,
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteTimeline extends StatelessWidget {
  final double startLat, startLon, endLat, endLon;
  final DateTime startTime, endTime;

  const _RouteTimeline({
    required this.startLat,
    required this.startLon,
    required this.startTime,
    required this.endLat,
    required this.endLon,
    required this.endTime,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _TimelineRow(
            color: AppColors.success,
            icon: Icons.play_arrow_rounded,
            label: 'Start',
            lat: startLat,
            lon: startLon,
            time: startTime,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const SizedBox(width: 17),
                Container(
                  width: 2,
                  height: 28,
                  color: AppColors.border,
                ),
              ],
            ),
          ),
          _TimelineRow(
            color: AppColors.danger,
            icon: Icons.flag_rounded,
            label: 'Finish',
            lat: endLat,
            lon: endLon,
            time: endTime,
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final double lat, lon;
  final DateTime time;

  const _TimelineRow({
    required this.color,
    required this.icon,
    required this.label,
    required this.lat,
    required this.lon,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 2),
              Text('${lat.toStringAsFixed(6)}, ${lon.toStringAsFixed(6)}',
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.textTertiary)),
            ],
          ),
        ),
        Text(FormatUtils.time(time),
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary)),
      ],
    );
  }
}
