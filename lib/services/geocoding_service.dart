import 'package:geocoding/geocoding.dart';
import 'package:flutter/material.dart';

class GeocodingService {
  static Future<String?> getAddress(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isEmpty) return null;

      final p = placemarks.first;

      final parts = [
        if (p.street != null && p.street!.isNotEmpty) p.street,
        if (p.subLocality != null && p.subLocality!.isNotEmpty) p.subLocality,
        if (p.locality != null && p.locality!.isNotEmpty) p.locality,
      ].whereType<String>().toList();

      return parts.isNotEmpty ? parts.join(', ') : null;
    } catch (e) {
      debugPrint('[GeocodingService] Error: $e');
      return null;
    }
  }
}
