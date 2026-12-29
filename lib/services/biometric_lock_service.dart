import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Device biometric and credential lock wrapper powered by `local_auth`.
///
/// Allows fallback to device PIN/pattern/password (`biometricOnly: false`) so
/// users are never permanently locked out of their account.
class BiometricLockService {
  BiometricLockService._();

  static final BiometricLockService instance = BiometricLockService._();

  final LocalAuthentication _auth = LocalAuthentication();

  bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> isAvailable() async {
    if (!isSupportedPlatform) return false;
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported || canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'Unlock Health Tracker to access your health data',
  }) async {
    if (!isSupportedPlatform) return false;
    try {
      final available = await isAvailable();
      if (!available) return false;
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
