import 'dart:convert';
import 'gps_point.dart';
import 'track_marker.dart';

enum SessionStatus { idle, recording, stopped }

class RecordingSession {
  final String id;
  final DateTime startedAt;
  DateTime? stoppedAt;

  final List<GpsPoint> path;

  final List<TrackMarker> markers;

  String? screenshotPath;

  SessionStatus status;

  RecordingSession({
    required this.id,
    required this.startedAt,
    this.stoppedAt,
    List<GpsPoint>? path,
    List<TrackMarker>? markers,
    this.screenshotPath,
    this.status = SessionStatus.idle,
  })  : path = path ?? [],
        markers = markers ?? [];

  double get totalDistanceMetres {
    if (path.length < 2) return 0;
    double dist = 0;
    for (int i = 1; i < path.length; i++) {
      dist += path[i - 1].distanceTo(path[i]);
    }
    return dist;
  }

  Duration? get duration =>
      stoppedAt != null ? stoppedAt!.difference(startedAt) : null;

  factory RecordingSession.fromJson(Map<String, dynamic> json) =>
      RecordingSession(
        id: json['id'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String),
        stoppedAt: json['stoppedAt'] != null
            ? DateTime.parse(json['stoppedAt'] as String)
            : null,
        path: (json['path'] as List<dynamic>)
            .map((e) => GpsPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        markers: (json['markers'] as List<dynamic>)
            .map((e) => TrackMarker.fromJson(e as Map<String, dynamic>))
            .toList(),
        screenshotPath: json['screenshotPath'] as String?,
        status: SessionStatus.values.byName(json['status'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'startedAt': startedAt.toIso8601String(),
        'stoppedAt': stoppedAt?.toIso8601String(),
        'path': path.map((p) => p.toJson()).toList(),
        'markers': markers.map((m) => m.toJson()).toList(),
        'screenshotPath': screenshotPath,
        'status': status.name,
      };

  String toJsonString() => jsonEncode(toJson());

  factory RecordingSession.fromJsonString(String raw) =>
      RecordingSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
