import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';
import 'dart:io';
import 'package:intl/intl.dart';

class ScreenshotService {
  static Future<String?> captureAndSave(
    GoogleMapController mapController, {
    String? sessionId,
  }) async {
    try {
      await Future.delayed(const Duration(milliseconds: 500));

      final Uint8List? bytes = await mapController.takeSnapshot();
      if (bytes == null) return null;

      final ts = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final filename = 'gps_track_${sessionId ?? ts}.png';

      final dir = await getApplicationDocumentsDirectory();
      final localPath = '${dir.path}/$filename';
      await File(localPath).writeAsBytes(bytes);

      await Gal.putImage(localPath);

      return localPath;
    } catch (e) {
      debugPrint('[ScreenshotService] Error: $e');
      return null;
    }
  }
}
