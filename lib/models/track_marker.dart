import 'gps_point.dart';

class TrackMarker {
  final String id;
  final GpsPoint position;
  final String label;
  final String? note;
  final String? address;
  final String? photoPath;
  final DateTime droppedAt;

  const TrackMarker({
    required this.id,
    required this.position,
    required this.label,
    this.note,
    this.address,
    this.photoPath,
    required this.droppedAt,
  });

  factory TrackMarker.fromJson(Map<String, dynamic> json) => TrackMarker(
        id: json['id'] as String,
        position: GpsPoint.fromJson(json['position'] as Map<String, dynamic>),
        label: json['label'] as String? ?? 'Waypoint',
        note: json['note'] as String?,
        address: json['address'] as String?,
        photoPath: json['photoPath'] as String?,
        droppedAt: DateTime.parse(json['droppedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'position': position.toJson(),
        'label': label,
        'note': note,
        'address': address,
        'photoPath': photoPath,
        'droppedAt': droppedAt.toIso8601String(),
      };
}
