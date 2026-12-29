import 'dart:async';

import 'package:flutter/material.dart';
import 'repositories/app_preferences_controller.dart';
import 'repositories/auth_repository.dart';
import 'repositories/health_repository.dart';
import 'services/biometric_lock_service.dart';
import 'services/firebase_bootstrap.dart';
import 'services/local_notification_service.dart';
import 'services/phone_step_sensor_service.dart';
import 'screens/splash_screen.dart';
import 'utils/app_themes.dart';

StreamSubscription<dynamic>? _authStateSub;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Restore saved light/dark/system theme, unit system, and lock preference
  // immediately before the first frame so there is no flash on cold start.
  try {
    await AppPreferencesController.instance.load();
  } catch (_) {
    // Non-fatal fallback to defaults.
  }

  String? initError;
  try {
    await FirebaseBootstrap.initialize();
    final user = AuthRepository.instance.currentUser;
    if (user != null) {
      HealthRepository.instance.bindUser(user.uid);
      unawaited(PhoneStepSensorService.instance.bindUser(user.uid));
    }
    await _authStateSub?.cancel();
    _authStateSub = AuthRepository.instance.authStateChanges.listen((nextUser) {
      if (nextUser == null) {
        HealthRepository.instance.clear();
        unawaited(PhoneStepSensorService.instance.resetForLogout());
      } else {
        HealthRepository.instance.bindUser(nextUser.uid);
        unawaited(PhoneStepSensorService.instance.bindUser(nextUser.uid));
      }
    });
  } catch (e) {
    initError = e.toString();
  }

  try {
    await LocalNotificationService.instance.initialize();
  } catch (_) {
    // Non-fatal on unsupported platforms or when permissions are denied.
  }

  runApp(HealthTrackerApp(firebaseInitError: initError));
}

class HealthTrackerApp extends StatelessWidget {
  final String? firebaseInitError;

  const HealthTrackerApp({
    super.key,
    this.firebaseInitError,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppPreferencesController.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Health Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppThemes.lightTheme,
          darkTheme: AppThemes.darkTheme,
          themeMode: AppPreferencesController.instance.flutterThemeMode,
          builder: (context, child) {
            AppColors.syncFromContext(context);
            return child ?? const SizedBox.shrink();
          },
          home: firebaseInitError != null
              ? _FirebaseErrorScreen(error: firebaseInitError!)
              : const _BiometricAppGate(child: SplashScreen()),
        );
      },
    );
  }
}

class _BiometricAppGate extends StatefulWidget {
  final Widget child;

  const _BiometricAppGate({required this.child});

  @override
  State<_BiometricAppGate> createState() => _BiometricAppGateState();
}

class _BiometricAppGateState extends State<_BiometricAppGate>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _authenticating = false;
  bool _promptedOnStart = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLockAndAuth());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused &&
        AppPreferencesController.instance.biometricLock &&
        AuthRepository.instance.currentUser != null) {
      setState(() => _locked = true);
    } else if (state == AppLifecycleState.resumed && _locked) {
      _unlock();
    }
  }

  Future<void> _maybeLockAndAuth() async {
    if (_promptedOnStart) return;
    _promptedOnStart = true;
    if (!AppPreferencesController.instance.biometricLock ||
        AuthRepository.instance.currentUser == null) {
      return;
    }
    final available = await BiometricLockService.instance.isAvailable();
    if (!available || !mounted) return;
    setState(() => _locked = true);
    await _unlock();
  }

  Future<void> _unlock() async {
    if (_authenticating) return;
    setState(() => _authenticating = true);
    final ok = await BiometricLockService.instance.authenticate();
    if (!mounted) return;
    setState(() {
      _authenticating = false;
      if (ok) _locked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_locked) return widget.child;

    return Scaffold(
      backgroundColor: AppColors.background(context, light: AppThemes.lightBackground),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 52,
                  color: AppThemes.orange,
                ),
                const SizedBox(height: 18),
                Text(
                  'Health Tracker is locked',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Verify your identity to access your private health records.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted(context),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _authenticating ? null : _unlock,
                    icon: const Icon(Icons.fingerprint_rounded),
                    label: Text(_authenticating ? 'Verifying...' : 'Unlock'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppThemes.orange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () async {
                    final available =
                        await BiometricLockService.instance.isAvailable();
                    if (!available) {
                      await AppPreferencesController.instance
                          .setBiometricLock(false);
                      if (mounted) setState(() => _locked = false);
                      return;
                    }
                    await AuthRepository.instance.logout();
                    if (mounted) setState(() => _locked = false);
                  },
                  child: const Text('Log out instead'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FirebaseErrorScreen extends StatelessWidget {
  final String error;

  const _FirebaseErrorScreen({required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background(context, light: AppThemes.lightBackground),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 48,
                  color: AppThemes.orange,
                ),
                const SizedBox(height: 16),
                Text(
                  'Unable to initialize Firebase',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
