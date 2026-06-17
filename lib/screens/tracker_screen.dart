import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../models/marker_style.dart';
import '../providers/tracker_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/tracker_controls.dart';
import '../widgets/stats_overlay.dart';
import '../widgets/session_summary_sheet.dart';

class TrackerScreen extends StatefulWidget {
  const TrackerScreen({super.key});

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> {
  void _showStylePicker(BuildContext context, TrackerProvider tracker) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Text('Position indicator',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            ...tracker.availableStyles
                .map((style) => RadioListTile<MarkerStyle>(
                      value: style,
                      groupValue: tracker.markerStyle,
                      activeColor: AppColors.primary,
                      title: Text(style.label,
                          style: const TextStyle(fontSize: 15)),
                      onChanged: (v) {
                        if (v != null) {
                          tracker.setMarkerStyle(v);
                          Navigator.pop(context);
                        }
                      },
                    )),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tracker = context.watch<TrackerProvider>();

    if (tracker.showSummary) {
      tracker.summaryShown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        SessionSummarySheet.show(context);
      });
    }

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: tracker.initialCameraPosition,
            onMapCreated: tracker.onMapCreated,
            onCameraMove: (_) => tracker.onCameraMove(),
            myLocationEnabled: false,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: true,
            polylines: {
              if (tracker.polylinePoints.length >= 2)
                Polyline(
                  polylineId: const PolylineId('track'),
                  points: tracker.polylinePoints,
                  color: AppColors.primary,
                  width: 5,
                  jointType: JointType.round,
                  endCap: Cap.roundCap,
                  startCap: Cap.roundCap,
                ),
            },
            markers: tracker.mapMarkers,
          ),
          const StatsOverlay(),
          if (tracker.errorMessage != null)
            Positioned(
              bottom: 130,
              left: 16,
              right: 16,
              child: Material(
                borderRadius: BorderRadius.circular(AppRadius.md),
                color: AppColors.danger,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Text(tracker.errorMessage!,
                      style:
                          const TextStyle(color: Colors.white, fontSize: 13)),
                ),
              ),
            ),
          if (!tracker.isFollowing)
            Positioned(
              bottom: 120,
              left: 20,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 0,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: tracker.recenterCamera,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.primary.withOpacity(0.25),
                            blurRadius: 12,
                            offset: const Offset(0, 4)),
                      ],
                    ),
                    child: const Icon(Icons.my_location_rounded,
                        color: AppColors.primaryDark, size: 22),
                  ),
                ),
              ),
            ),
          Positioned(bottom: 120, right: 20, child: const TrackerControls()),
          Positioned(
            top: 50,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: [
                  BoxShadow(
                      color: AppColors.primary.withOpacity(0.15),
                      blurRadius: 14,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.pets_rounded,
                        color: AppColors.primaryDark, size: 17),
                  ),
                  const SizedBox(width: 10),
                  const Text('GPS Tracker',
                      style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15)),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _showStylePicker(context, tracker),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      child: const Icon(Icons.tune_rounded,
                          color: AppColors.primaryDark, size: 20),
                    ),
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
