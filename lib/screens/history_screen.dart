import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/recording_session.dart';
import '../services/session_storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'history_detail_screen.dart';
import 'map_photo_view_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _storage = SessionStorageService();
  List<RecordingSession> _sessions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sessions = await _storage.loadAll();
    if (mounted)
      setState(() {
        _sessions = sessions;
        _loading = false;
      });
  }

  Future<void> _delete(RecordingSession session) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md)),
        title: const Text('Delete walk?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _storage.delete(session.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceMuted,
      appBar: AppBar(title: const Text('Walk History')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _sessions.isEmpty
              ? _emptyState()
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _sessions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => _SessionCard(
                      session: _sessions[i],
                      onTap: () async {
                        await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  HistoryDetailScreen(session: _sessions[i]),
                            ));
                        _load();
                      },
                      onDelete: () => _delete(_sessions[i]),
                    ),
                  ),
                ),
    );
  }

  Widget _emptyState() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                  color: AppColors.primaryLight, shape: BoxShape.circle),
              child: const Icon(Icons.pets_rounded,
                  size: 48, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            const Text('No walks yet',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            const Text('Start a walk to see it here',
                style: TextStyle(fontSize: 13, color: AppColors.textTertiary)),
          ],
        ),
      );
}

class _SessionCard extends StatelessWidget {
  final RecordingSession session;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _SessionCard(
      {required this.session, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final distKm = session.totalDistanceMetres / 1000;
    final duration = session.duration;
    final dateStr = DateFormat('EEE, dd MMM').format(session.startedAt);
    final timeStr = DateFormat('HH:mm').format(session.startedAt);
    final hasShot = session.screenshotPath != null &&
        File(session.screenshotPath!).existsSync();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasShot)
            GestureDetector(
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MapPhotoViewScreen(
                      imagePath: session.screenshotPath!,
                      title: '$dateStr · $timeStr',
                    ),
                  )),
              child: Hero(
                tag: session.screenshotPath!,
                child: Image.file(File(session.screenshotPath!),
                    height: 150, width: double.infinity, fit: BoxFit.cover),
              ),
            )
          else
            Container(
              height: 90,
              color: AppColors.primaryLight,
              child: const Center(
                child: Icon(Icons.map_outlined,
                    size: 36, color: AppColors.primary),
              ),
            ),
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 12, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Text('$dateStr · $timeStr',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textTertiary)),
                      const Spacer(),
                      InkWell(
                        onTap: onDelete,
                        borderRadius: BorderRadius.circular(20),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.delete_outline_rounded,
                              size: 18, color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _Chip(
                          label: distKm >= 1
                              ? '${distKm.toStringAsFixed(2)} km'
                              : '${session.totalDistanceMetres.toStringAsFixed(0)} m'),
                      const SizedBox(width: 8),
                      if (duration != null)
                        _Chip(label: FormatUtils.duration(duration)),
                      const SizedBox(width: 8),
                      _Chip(label: '${session.markers.length} markers'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  const _Chip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600)),
    );
  }
}
