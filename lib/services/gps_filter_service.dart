import 'dart:math' as math;
import '../models/gps_point.dart';

class GpsFilterService {
  final double maxAccuracyMetres;
  final double maxSpeedKmh;
  final double minDistanceMetres;

  final int smoothingWindow;

  const GpsFilterService({
    this.maxAccuracyMetres = 25.0,
    this.maxSpeedKmh = 250.0,
    this.minDistanceMetres = 1.0,
    this.smoothingWindow = 2,
  });

  bool accept(GpsPoint candidate, {GpsPoint? previous}) {
    if (!candidate.isAccurate(maxAccuracy: maxAccuracyMetres)) return false;
    if (previous == null) return true;

    final distM = previous.distanceTo(candidate);
    final elapsedSec =
        candidate.timestamp.difference(previous.timestamp).inMilliseconds /
            1000.0;

    if (elapsedSec > 0) {
      final impliedSpeedKmh = (distM / elapsedSec) * 3.6;
      if (impliedSpeedKmh > maxSpeedKmh) return false;
    }

    if (distM < minDistanceMetres) return false;
    return true;
  }

  List<GpsPoint> smooth(List<GpsPoint> path) {
    if (path.length < 3) return path;

    final result = <GpsPoint>[];

    for (int i = 0; i < path.length; i++) {
      final start = math.max(0, i - smoothingWindow + 1);
      final window = path.sublist(start, i + 1);

      double totalWeight = 0;
      double latSum = 0;
      double lonSum = 0;

      for (int j = 0; j < window.length; j++) {
        final weight = math.pow(2.0, j).toDouble();
        latSum += window[j].latitude * weight;
        lonSum += window[j].longitude * weight;
        totalWeight += weight;
      }

      result.add(GpsPoint(
        id: path[i].id,
        latitude: latSum / totalWeight,
        longitude: lonSum / totalWeight,
        altitude: path[i].altitude,
        accuracy: path[i].accuracy,
        speed: path[i].speed,
        heading: path[i].heading,
        timestamp: path[i].timestamp,
      ));
    }

    return result;
  }

  List<GpsPoint> filterAll(List<GpsPoint> raw) {
    final accepted = <GpsPoint>[];
    for (final point in raw) {
      if (accept(point, previous: accepted.isEmpty ? null : accepted.last)) {
        accepted.add(point);
      }
    }
    return smooth(accepted);
  }
}
