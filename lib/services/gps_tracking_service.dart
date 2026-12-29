import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

enum GpsTrackingState {
  idle,
  gpsDisabled,
  permissionDenied,
  tracking,
  paused,
  error,
}

/// Phone GPS tracker for walking, running, and cycling sessions.
///
/// Uses NO external wearables. Calculates distance, pace, speed, duration, and
/// estimated MET calories (clearly marked as estimates based on profile weight).
class GpsTrackingService extends ChangeNotifier {
  GpsTrackingService._();

  static final GpsTrackingService instance = GpsTrackingService._();

  StreamSubscription<Position>? _positionSub;
  Timer? _elapsedTimer;
  Position? _lastPosition;
  GpsTrackingState _state = GpsTrackingState.idle;
  String? _errorMessage;
  String _activityType = 'Walking';
  double _distanceMeters = 0;
  double _currentSpeedMps = 0;
  int _elapsedSeconds = 0;
  int _routePointCount = 0;

  GpsTrackingState get state => _state;
  String? get errorMessage => _errorMessage;
  String get activityType => _activityType;
  double get distanceKm => _distanceMeters / 1000.0;
  double get speedKmh => _currentSpeedMps * 3.6;
  int get elapsedSeconds => _elapsedSeconds;
  int get routePointCount => _routePointCount;
  bool get isTracking => _state == GpsTrackingState.tracking;
  bool get isPaused => _state == GpsTrackingState.paused;
  bool get isActive =>
      _state == GpsTrackingState.tracking || _state == GpsTrackingState.paused;

  /// Average pace in minutes per kilometer (null if insufficient distance).
  double? get paceMinPerKm {
    if (distanceKm < 0.02 || _elapsedSeconds <= 0) return null;
    return (_elapsedSeconds / 60.0) / distanceKm;
  }

  /// Estimates calories burned using standard MET values × weight (kg) × hours.
  /// Always labeled as an estimate — never presented as a clinical sensor value.
  static int estimateCalories({
    required String activityType,
    required double weightKg,
    required double durationMinutes,
  }) {
    if (durationMinutes <= 0 || weightKg <= 0) return 0;
    final lower = activityType.toLowerCase();
    double met = 3.8; // brisk walking default
    if (lower.contains('run')) {
      met = 8.5;
    } else if (lower.contains('cycl') || lower.contains('bike')) {
      met = 6.8;
    } else if (lower.contains('strength')) {
      met = 5.0;
    } else if (lower.contains('mobility') || lower.contains('stretch')) {
      met = 2.5;
    }
    final kcal = met * weightKg * (durationMinutes / 60.0);
    return kcal.round();
  }

  Future<bool> startSession(String activityType) async {
    _activityType = activityType;
    _errorMessage = null;

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _state = GpsTrackingState.gpsDisabled;
      _errorMessage = 'Location / GPS is turned off. Enable GPS to track distance.';
      notifyListeners();
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      _state = GpsTrackingState.permissionDenied;
      _errorMessage = 'Location permission denied. Distance tracking unavailable.';
      notifyListeners();
      return false;
    }
    if (permission == LocationPermission.deniedForever) {
      _state = GpsTrackingState.permissionDenied;
      _errorMessage =
          'Location permission is permanently denied. Enable it in Android App Settings.';
      notifyListeners();
      return false;
    }

    await _cancelStreams();
    _distanceMeters = 0;
    _currentSpeedMps = 0;
    _elapsedSeconds = 0;
    _routePointCount = 0;
    _lastPosition = null;
    _state = GpsTrackingState.tracking;
    notifyListeners();

    _startElapsedTimer();
    _subscribePositions();
    return true;
  }

  void pauseSession() {
    if (_state != GpsTrackingState.tracking) return;
    _elapsedTimer?.cancel();
    _positionSub?.pause();
    _currentSpeedMps = 0;
    _state = GpsTrackingState.paused;
    notifyListeners();
  }

  void resumeSession() {
    if (_state != GpsTrackingState.paused) return;
    _lastPosition = null; // avoid jumping distance across paused gap
    _state = GpsTrackingState.tracking;
    _startElapsedTimer();
    _positionSub?.resume();
    notifyListeners();
  }

  Future<void> stopSession() async {
    await _cancelStreams();
    _state = GpsTrackingState.idle;
    _currentSpeedMps = 0;
    notifyListeners();
  }

  void _startElapsedTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsedSeconds++;
      notifyListeners();
    });
  }

  void _subscribePositions() {
    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // battery-safe 5-meter update filter
    );
    _positionSub = Geolocator.getPositionStream(locationSettings: settings)
        .listen(
      (position) {
        if (_state != GpsTrackingState.tracking) return;
        // Ignore inaccurate GPS fixes (> 35m error radius).
        if (position.accuracy > 35) return;

        final prev = _lastPosition;
        if (prev != null) {
          final delta = Geolocator.distanceBetween(
            prev.latitude,
            prev.longitude,
            position.latitude,
            position.longitude,
          );
          // Reject impossible GPS teleports.
          if (delta >= 1.5 && delta < 250) {
            _distanceMeters += delta;
          }
        }
        _lastPosition = position;
        _currentSpeedMps = position.speed >= 0 ? position.speed : 0;
        _routePointCount++;
        notifyListeners();
      },
      onError: (_) {
        _state = GpsTrackingState.error;
        _errorMessage = 'Lost GPS signal. Distance paused.';
        notifyListeners();
      },
    );
  }

  Future<void> _cancelStreams() async {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
    await _positionSub?.cancel();
    _positionSub = null;
  }

  @override
  void dispose() {
    _cancelStreams();
    super.dispose();
  }
}
