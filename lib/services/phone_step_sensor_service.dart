import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/health_repository.dart';
import '../utils/date_utils.dart';

enum StepSensorStatus {
  idle,
  unsupportedPlatform,
  permissionDenied,
  unavailable,
  listening,
}

class StepDeltaResult {
  final int nextAccumulatedToday;
  final int addedDelta;
  final bool resetDetected;

  const StepDeltaResult({
    required this.nextAccumulatedToday,
    required this.addedDelta,
    required this.resetDetected,
  });
}

/// Real Android hardware step-counter integration (`TYPE_STEP_COUNTER`).
///
/// - Uses NO external wearables, Honor Band, Huawei Health, or fake values.
/// - Handles app restarts, midnight date rollover, and device reboot resets
///   (`currentReading < lastReading`).
/// - Prevents duplicate Firestore syncs by tracking `_syncedTodaySteps`.
class PhoneStepSensorService extends ChangeNotifier {
  PhoneStepSensorService._();

  static final PhoneStepSensorService instance = PhoneStepSensorService._();

  static const _kEnabledPrefix = 'step_sensor_enabled_';
  static const _kDateKeyPrefix = 'step_sensor_date_key_';
  static const _kLastRawPrefix = 'step_sensor_last_raw_';
  static const _kAccumulatedPrefix = 'step_sensor_accumulated_today_';
  static const _kSyncedPrefix = 'step_sensor_synced_today_';

  StreamSubscription<StepCount>? _subscription;
  StepSensorStatus _status = StepSensorStatus.idle;
  String? _statusMessage;
  String? _boundUid;
  int? _lastRawSensorCount;
  String? _lastDateKey;
  int _accumulatedToday = 0;
  int _syncedToday = 0;
  bool _isEnabled = false;
  bool _isSyncing = false;
  bool _initialized = false;

  @visibleForTesting
  static String storageKeyForUser(String prefix, String uid) => '$prefix$uid';

  String? get _activeUid => _boundUid ?? HealthRepository.instance.uid;

  String _key(String prefix, String uid) => storageKeyForUser(prefix, uid);

  StepSensorStatus get status => _status;
  String? get statusMessage => _statusMessage;
  bool get isEnabled => _isEnabled;
  bool get isListening => _status == StepSensorStatus.listening;
  int get accumulatedToday => _accumulatedToday;
  int get unsyncedSteps =>
      (_accumulatedToday - _syncedToday).clamp(0, 200000);
  bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Pure step-delta calculation for testing restart, reboot, and rollover.
  static StepDeltaResult computeStepDelta({
    required int currentReading,
    required int? lastReading,
    required String currentDateKey,
    required String? lastDateKey,
    required int accumulatedToday,
  }) {
    final safeCurrent = currentReading < 0 ? 0 : currentReading;

    // New calendar day: start fresh from the current hardware baseline.
    if (lastDateKey == null || lastDateKey != currentDateKey) {
      return const StepDeltaResult(
        nextAccumulatedToday: 0,
        addedDelta: 0,
        resetDetected: false,
      );
    }

    // First reading of the session: establish baseline without inflating count.
    if (lastReading == null) {
      return StepDeltaResult(
        nextAccumulatedToday: accumulatedToday,
        addedDelta: 0,
        resetDetected: false,
      );
    }

    // Device reboot / hardware counter reset (`current < previous`).
    if (safeCurrent < lastReading) {
      return StepDeltaResult(
        nextAccumulatedToday: accumulatedToday + safeCurrent,
        addedDelta: safeCurrent,
        resetDetected: true,
      );
    }

    final delta = safeCurrent - lastReading;
    return StepDeltaResult(
      nextAccumulatedToday: accumulatedToday + delta,
      addedDelta: delta,
      resetDetected: false,
    );
  }

  Future<void> initialize({String? uid}) async {
    final targetUid = uid ?? HealthRepository.instance.uid;
    if (targetUid != null && targetUid.isNotEmpty) {
      await bindUser(targetUid);
      return;
    }
    if (_initialized) return;
    _initialized = true;
    if (!isSupportedPlatform) {
      _status = StepSensorStatus.unsupportedPlatform;
      _statusMessage = 'Phone step counter sensor is available on Android devices.';
    }
    notifyListeners();
  }

  /// Loads UID-scoped sensor state so step deltas from one account can never
  /// leak into another account on the same device.
  Future<void> bindUser(String uid) async {
    if (uid.trim().isEmpty) return;
    if (_boundUid == uid && _initialized) return;

    await _subscription?.cancel();
    _subscription = null;
    _boundUid = uid;
    _initialized = true;

    final prefs = await SharedPreferences.getInstance();
    _isEnabled = prefs.getBool(_key(_kEnabledPrefix, uid)) ?? false;
    _lastDateKey = prefs.getString(_key(_kDateKeyPrefix, uid));
    _lastRawSensorCount = prefs.getInt(_key(_kLastRawPrefix, uid));
    _accumulatedToday = prefs.getInt(_key(_kAccumulatedPrefix, uid)) ?? 0;
    _syncedToday = prefs.getInt(_key(_kSyncedPrefix, uid)) ?? 0;

    final today = HealthDateUtils.todayKey;
    if (_lastDateKey != today) {
      _lastDateKey = today;
      _accumulatedToday = 0;
      _syncedToday = 0;
      await _persistState(prefs, uid);
    }

    if (!isSupportedPlatform) {
      _status = StepSensorStatus.unsupportedPlatform;
      _statusMessage = 'Phone step counter sensor is available on Android devices.';
    } else if (_isEnabled) {
      await start();
    } else {
      _status = StepSensorStatus.idle;
      _statusMessage = 'Phone step sensor paused.';
    }
    notifyListeners();
  }

  /// Stops active pedometer listeners and clears in-memory state on logout or
  /// account switch without modifying another user's stored preferences.
  Future<void> resetForLogout() async {
    await _subscription?.cancel();
    _subscription = null;
    _boundUid = null;
    _initialized = false;
    _isEnabled = false;
    _isSyncing = false;
    _lastRawSensorCount = null;
    _lastDateKey = null;
    _accumulatedToday = 0;
    _syncedToday = 0;
    _status = StepSensorStatus.idle;
    _statusMessage = 'Phone step sensor paused.';
    notifyListeners();
  }

  Future<bool> start() async {
    if (!isSupportedPlatform) {
      _status = StepSensorStatus.unsupportedPlatform;
      _statusMessage = 'Phone step counter sensor is available on Android devices.';
      notifyListeners();
      return false;
    }

    final perm = await Permission.activityRecognition.request();
    final uid = _activeUid;
    if (!perm.isGranted) {
      _status = StepSensorStatus.permissionDenied;
      _statusMessage = perm.isPermanentlyDenied
          ? 'Physical activity permission is permanently denied. Enable it in Android App Settings.'
          : 'Physical activity permission is required to read the phone step sensor.';
      _isEnabled = false;
      if (uid != null && uid.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_key(_kEnabledPrefix, uid), false);
      }
      notifyListeners();
      return false;
    }

    await _subscription?.cancel();
    _isEnabled = true;
    _status = StepSensorStatus.listening;
    _statusMessage = 'Listening to phone step counter sensor.';

    if (uid != null && uid.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key(_kEnabledPrefix, uid), true);
    }
    notifyListeners();

    try {
      _subscription = Pedometer.stepCountStream.listen(
        _onStepCount,
        onError: (Object error) {
          _status = StepSensorStatus.unavailable;
          _statusMessage =
              'Step counter sensor is unavailable on this device. You can still add steps manually.';
          _isEnabled = false;
          notifyListeners();
        },
        cancelOnError: false,
      );
      return true;
    } catch (_) {
      _status = StepSensorStatus.unavailable;
      _statusMessage =
          'Step counter sensor is unavailable on this device. You can still add steps manually.';
      _isEnabled = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    _isEnabled = false;
    _status = StepSensorStatus.idle;
    _statusMessage = 'Phone step sensor paused.';
    final uid = _activeUid;
    if (uid != null && uid.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key(_kEnabledPrefix, uid), false);
    }
    notifyListeners();
  }

  Future<void> _onStepCount(StepCount event) async {
    final uid = _activeUid;
    if (uid == null || uid.isEmpty) return;

    final today = HealthDateUtils.todayKey;
    final dayChanged = _lastDateKey != today;

    final result = computeStepDelta(
      currentReading: event.steps,
      lastReading: _lastRawSensorCount,
      currentDateKey: today,
      lastDateKey: _lastDateKey,
      accumulatedToday: _accumulatedToday,
    );

    if (dayChanged) {
      _syncedToday = 0;
    }

    _lastDateKey = today;
    _lastRawSensorCount = event.steps;
    _accumulatedToday = result.nextAccumulatedToday;

    if (result.resetDetected) {
      _statusMessage = 'Sensor counter reset detected after reboot. Tracking continued safely.';
    } else {
      _statusMessage = 'Tracking active via phone step counter sensor.';
    }

    final prefs = await SharedPreferences.getInstance();
    await _persistState(prefs, uid);
    notifyListeners();

    // Auto-sync once at least 25 new steps accumulate (avoids noisy Firestore writes).
    if (unsyncedSteps >= 25) {
      await syncUnsyncedToFirestore();
    }
  }

  /// Writes only newly accumulated sensor steps to Firestore (no duplicates).
  Future<int> syncUnsyncedToFirestore() async {
    if (_isSyncing) return 0;
    final delta = unsyncedSteps;
    if (delta <= 0) return 0;
    final uid = _activeUid;
    if (uid == null || uid.isEmpty || HealthRepository.instance.uid != uid) {
      return 0;
    }

    _isSyncing = true;
    try {
      await HealthRepository.instance.addSteps(
        delta,
        notes: 'Phone step counter sensor',
      );
      _syncedToday += delta;
      final prefs = await SharedPreferences.getInstance();
      await _persistState(prefs, uid);
      notifyListeners();
      return delta;
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _persistState(SharedPreferences prefs, String uid) async {
    if (_lastDateKey != null) {
      await prefs.setString(_key(_kDateKeyPrefix, uid), _lastDateKey!);
    }
    if (_lastRawSensorCount != null) {
      await prefs.setInt(_key(_kLastRawPrefix, uid), _lastRawSensorCount!);
    }
    await prefs.setInt(_key(_kAccumulatedPrefix, uid), _accumulatedToday);
    await prefs.setInt(_key(_kSyncedPrefix, uid), _syncedToday);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
