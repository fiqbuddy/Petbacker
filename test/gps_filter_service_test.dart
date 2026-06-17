import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';
import 'package:gps_tracker/models/gps_point.dart';
import 'package:gps_tracker/services/gps_filter_service.dart';

const _uuid = Uuid();

GpsPoint _pt({
  required double lat,
  required double lon,
  double accuracy = 10.0,
  double? speed,
  DateTime? time,
}) =>
    GpsPoint(
      id: _uuid.v4(),
      latitude: lat,
      longitude: lon,
      accuracy: accuracy,
      speed: speed,
      timestamp: time ?? DateTime.now(),
    );

void main() {
  group('GpsFilterService', () {
    const filter = GpsFilterService(
      maxAccuracyMetres: 30,
      maxSpeedKmh: 100,
      minDistanceMetres: 3,
    );

    test('accepts point with accuracy within threshold', () {
      final pt = _pt(lat: 3.0, lon: 101.0, accuracy: 15);
      expect(filter.accept(pt), isTrue);
    });

    test('rejects point exceeding accuracy threshold', () {
      final pt = _pt(lat: 3.0, lon: 101.0, accuracy: 50);
      expect(filter.accept(pt), isFalse);
    });

    test('rejects point too close to previous (GPS jitter)', () {
      final prev = _pt(lat: 3.000000, lon: 101.000000);

      final candidate = _pt(lat: 3.000001, lon: 101.000001);
      expect(filter.accept(candidate, previous: prev), isFalse);
    });

    test('accepts point sufficiently far from previous', () {
      final prev = _pt(
        lat: 3.0000,
        lon: 101.0000,
        time: DateTime.now().subtract(const Duration(seconds: 5)),
      );
      final candidate = _pt(
        lat: 3.0004,
        lon: 101.0000,
        time: DateTime.now(),
      );
      expect(filter.accept(candidate, previous: prev), isTrue);
    });

    test('rejects teleporting point (implausibly fast)', () {
      final t0 = DateTime.now();
      final prev = _pt(lat: 3.0, lon: 101.0, time: t0);
      final candidate = _pt(
        lat: 3.09,
        lon: 101.0,
        time: t0.add(const Duration(seconds: 1)),
      );
      expect(filter.accept(candidate, previous: prev), isFalse);
    });

    test('filterAll retains only valid points', () {
      final t0 = DateTime.now();
      final raw = [
        _pt(lat: 3.0000, lon: 101.0000, accuracy: 10, time: t0),
        _pt(
            lat: 3.0000,
            lon: 101.0000,
            accuracy: 80,
            time: t0.add(const Duration(seconds: 1))),
        _pt(
            lat: 3.0004,
            lon: 101.0000,
            accuracy: 10,
            time: t0.add(const Duration(seconds: 10))),
        _pt(
            lat: 3.0904,
            lon: 101.0000,
            accuracy: 10,
            time: t0.add(const Duration(seconds: 11))),
      ];

      final accepted = filter.filterAll(raw);
      expect(accepted.length, 2);
    });
  });
}
