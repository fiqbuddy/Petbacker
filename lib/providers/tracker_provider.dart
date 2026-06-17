import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/gps_point.dart';
import '../models/track_marker.dart';
import '../models/marker_style.dart';
import '../models/recording_session.dart';
import '../services/gps_filter_service.dart';
import '../services/screenshot_service.dart';
import '../services/session_storage_service.dart';
import '../services/marker_icon_service.dart';
import '../utils/format_utils.dart';
import '../services/geocoding_service.dart';
import '../widgets/add_marker_sheet.dart';

class TrackerProvider extends ChangeNotifier {
  final GpsFilterService _filter;
  final SessionStorageService _storage;
  final _uuid = const Uuid();

  TrackerProvider({
    GpsFilterService? filter,
    SessionStorageService? storage,
  })  : _filter = filter ??
            const GpsFilterService(
              maxAccuracyMetres: 25.0,
              maxSpeedKmh: 250.0,
              minDistanceMetres: 1.0,
              smoothingWindow: 4,
            ),
        _storage = storage ?? SessionStorageService() {
    _init();
  }

  RecordingSession? _session;
  RecordingSession? get session => _session;

  SessionStatus get status => _session?.status ?? SessionStatus.idle;
  bool get isRecording => status == SessionStatus.recording;
  bool get isStopped => status == SessionStatus.stopped;

  bool _showSummary = false;
  bool get showSummary => _showSummary;

  void summaryShown() {
    _showSummary = false;
  }

  Position? _currentPosition;
  Position? get currentPosition => _currentPosition;

  bool _isFollowing = true;
  bool get isFollowing => _isFollowing;

  bool _hideIndicatorForScreenshot = false;

  GoogleMapController? _mapController;

  String? errorMessage;

  MarkerStyle _markerStyle = MarkerStyle.dot;
  MarkerStyle get markerStyle => _markerStyle;

  BitmapDescriptor? _currentPositionIcon;

  StreamSubscription<Position>? _passiveSub;
  StreamSubscription<Position>? _recordingSub;

  Future<void> _init() async {
    await _loadMarkerStyle();
    await _getLastKnownPosition();
    await _startPassiveLocationUpdates();
  }

  Future<void> _getLastKnownPosition() async {
    final permitted = await _ensureLocationPermission();
    if (!permitted) return;
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        _currentPosition = last;
        notifyListeners();
      }
      final fresh = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _currentPosition = fresh;
      notifyListeners();
    } catch (e) {
      debugPrint('[TrackerProvider] Initial position error: $e');
    }
  }

  Future<void> _startPassiveLocationUpdates() async {
    final permitted = await _ensureLocationPermission();
    if (!permitted) return;

    _passiveSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((position) {
      _currentPosition = position;
      if (_isFollowing) _animateTo(position.latitude, position.longitude);
      notifyListeners();
    });
  }

  void onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    if (_currentPosition != null) {
      Future.delayed(const Duration(milliseconds: 200), () {
        _animateToPosition(_currentPosition!, zoom: 16);
      });
    }
  }

  CameraPosition get initialCameraPosition {
    final pos = _currentPosition;
    if (pos != null) {
      return CameraPosition(
        target: LatLng(pos.latitude, pos.longitude),
        zoom: 16,
      );
    }
    return const CameraPosition(target: LatLng(0, 0), zoom: 2);
  }

  void onCameraMove() {
    if (_isFollowing) {
      _isFollowing = false;
      notifyListeners();
    }
  }

  void recenterCamera() {
    if (_currentPosition == null) return;
    _isFollowing = true;
    _animateToPosition(_currentPosition!, zoom: 16);
    notifyListeners();
  }

  void _animateTo(double lat, double lng) {
    _mapController?.animateCamera(
      CameraUpdate.newLatLng(LatLng(lat, lng)),
    );
  }

  void _animateToPosition(Position pos, {double zoom = 16}) {
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(pos.latitude, pos.longitude),
          zoom: zoom,
        ),
      ),
    );
  }

  List<MarkerStyle> get availableStyles => MarkerStyle.values;

  Future<void> setMarkerStyle(MarkerStyle style) async {
    _markerStyle = style;
    _currentPositionIcon = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('marker_style', style.name);
    await _preloadIcon();
    notifyListeners();
  }

  Future<void> _loadMarkerStyle() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('marker_style');
    if (saved != null) {
      _markerStyle = MarkerStyle.values.firstWhere(
        (e) => e.name == saved,
        orElse: () => MarkerStyle.dot,
      );
    }
    await _preloadIcon();
    notifyListeners();
  }

  Future<void> _preloadIcon() async {
    _currentPositionIcon =
        await MarkerIconService.fromEmoji(_markerStyle.emoji);
  }

  List<LatLng> get polylinePoints {
    if (_session == null || _session!.path.isEmpty) return [];
    return _filter
        .smooth(_session!.path)
        .map((p) => LatLng(p.latitude, p.longitude))
        .toList();
  }

  Set<Marker> get mapMarkers {
    final markers = <Marker>{};

    for (final m in _session?.markers ?? []) {
      markers.add(Marker(
        markerId: MarkerId(m.id),
        position: LatLng(m.position.latitude, m.position.longitude),
        infoWindow: InfoWindow(
          title: m.label,
          snippet: FormatUtils.time(m.droppedAt),
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ));
    }

    if (_session != null &&
        _session!.status == SessionStatus.stopped &&
        _session!.path.isNotEmpty) {
      final start = _session!.path.first;
      final end = _session!.path.last;

      markers.add(Marker(
        markerId: const MarkerId('__start__'),
        position: LatLng(start.latitude, start.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Start'),
        zIndex: 98,
      ));

      markers.add(Marker(
        markerId: const MarkerId('__end__'),
        position: LatLng(end.latitude, end.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(title: 'Finish'),
        zIndex: 98,
      ));
    }

    if (_currentPosition != null &&
        _currentPositionIcon != null &&
        !_hideIndicatorForScreenshot) {
      markers.add(Marker(
        markerId: const MarkerId('__current_position__'),
        position:
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        icon: _currentPositionIcon!,
        anchor: const Offset(0.5, 0.92),
        infoWindow: const InfoWindow(title: 'You are here'),
        zIndex: 99,
      ));
    }

    return markers;
  }

  String get formattedDistance =>
      FormatUtils.distance(_session?.totalDistanceMetres ?? 0);

  String get formattedDuration {
    if (_session == null) return '00:00';
    final d = DateTime.now().difference(_session!.startedAt);
    return FormatUtils.durationShort(d);
  }

  int get recordedPointCount => _session?.path.length ?? 0;
  int get markerCount => _session?.markers.length ?? 0;

  String get accuracyLabel {
    final acc = _currentPosition?.accuracy;
    if (acc == null) return '—';
    return '±${acc.toStringAsFixed(0)}m';
  }

  AccuracyLevel get accuracyLevel {
    final acc = _currentPosition?.accuracy;
    if (acc == null) return AccuracyLevel.unknown;
    if (acc <= 10) return AccuracyLevel.good;
    if (acc <= 30) return AccuracyLevel.fair;
    return AccuracyLevel.poor;
  }

  Future<void> startRecording() async {
    if (isRecording) return;
    final permitted = await _ensureLocationPermission();
    if (!permitted) return;

    _session = RecordingSession(
      id: _uuid.v4(),
      startedAt: DateTime.now(),
      status: SessionStatus.recording,
    );
    _isFollowing = true;

    _recordingSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 2,
      ),
    ).listen((position) {
      _currentPosition = position;
      final candidate = _positionToGpsPoint(position);
      final previous = _session!.path.isEmpty ? null : _session!.path.last;
      if (_filter.accept(candidate, previous: previous)) {
        _session!.path.add(candidate);
        if (_isFollowing) _animateTo(position.latitude, position.longitude);
      }
      notifyListeners();
    }, onError: _onPositionError);

    errorMessage = null;
    notifyListeners();
  }

  Future<void> dropMarker(MarkerFormResult result) async {
    if (!isRecording || _currentPosition == null) return;

    final point = _positionToGpsPoint(_currentPosition!);

    final address = await GeocodingService.getAddress(
      point.latitude,
      point.longitude,
    );

    _session!.markers.add(TrackMarker(
      id: _uuid.v4(),
      position: point,
      label: result.label,
      note: result.note,
      address: address,
      photoPath: result.photoPath,
      droppedAt: DateTime.now(),
    ));
    notifyListeners();
  }

  Future<void> stopRecording() async {
    if (!isRecording) return;

    await _recordingSub?.cancel();
    _recordingSub = null;

    _session!.status = SessionStatus.stopped;
    _session!.stoppedAt = DateTime.now();
    if (_mapController != null && _session!.path.isNotEmpty) {
      final bounds = _boundsFromPath(
        _session!.path.map((p) => LatLng(p.latitude, p.longitude)).toList(),
      );
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 60),
      );
      await Future.delayed(const Duration(milliseconds: 1200));
    }

    _hideIndicatorForScreenshot = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 150));

    if (_mapController != null) {
      _session!.screenshotPath = await ScreenshotService.captureAndSave(
        _mapController!,
        sessionId: _session!.id,
      );
    }

    _hideIndicatorForScreenshot = false;
    await _storage.save(_session!);

    _showSummary = true;
    notifyListeners();
  }

  void reset() {
    _recordingSub?.cancel();
    _recordingSub = null;
    _session = null;
    errorMessage = null;
    _isFollowing = true;
    _showSummary = false;
    notifyListeners();
  }

  void _onPositionError(Object error) {
    errorMessage = 'GPS error: $error';
    notifyListeners();
  }

  GpsPoint _positionToGpsPoint(Position p) => GpsPoint(
        id: _uuid.v4(),
        latitude: p.latitude,
        longitude: p.longitude,
        altitude: p.altitude,
        accuracy: p.accuracy,
        speed: p.speed,
        heading: p.heading,
        timestamp: p.timestamp,
      );

  Future<bool> _ensureLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      errorMessage =
          'Location permission permanently denied. Enable it in Settings.';
      notifyListeners();
      return false;
    }
    if (permission == LocationPermission.denied) {
      errorMessage = 'Location permission denied.';
      notifyListeners();
      return false;
    }
    return true;
  }

  LatLngBounds _boundsFromPath(List<LatLng> points) {
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  @override
  void dispose() {
    _passiveSub?.cancel();
    _recordingSub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }
}

enum AccuracyLevel { good, fair, poor, unknown }
