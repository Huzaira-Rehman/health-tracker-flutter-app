import 'package:flutter/foundation.dart';

/// Supported Health Connect / platform integration status.
///
/// This service NEVER fabricates connected devices or sensor readings.
enum HealthPlatformStatus {
  notConfigured,
  unsupportedPlatform,
  permissionRequired,
  ready,
}

/// Integration scaffold for Android Health Connect / BLE health devices.
///
/// To enable live device sync on a physical Android phone:
/// 1. Add the `health` package (or a BLE plugin for a specific device protocol).
/// 2. Declare `android.permission.ACTIVITY_RECOGNITION` and Health Connect
///    read permissions (`READ_STEPS`, `READ_HEART_RATE`, `READ_SLEEP`, etc.)
///    in `android/app/src/main/AndroidManifest.xml`.
/// 3. Verify `minSdk >= 26` for Health Connect support and test on hardware.
class HealthConnectService {
  HealthConnectService._();

  static final HealthConnectService instance = HealthConnectService._();

  static const List<String> requiredAndroidPermissions = [
    'android.permission.ACTIVITY_RECOGNITION',
    'android.permission.health.READ_STEPS',
    'android.permission.health.READ_HEART_RATE',
    'android.permission.health.READ_SLEEP',
    'android.permission.health.READ_OXYGEN_SATURATION',
    'android.permission.health.READ_BODY_TEMPERATURE',
  ];

  bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  HealthPlatformStatus get status => isSupportedPlatform
      ? HealthPlatformStatus.notConfigured
      : HealthPlatformStatus.unsupportedPlatform;

  bool get isConnected => false;
}
