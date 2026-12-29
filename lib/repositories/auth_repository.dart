import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/account_deletion_service.dart';
import '../services/auth_service.dart';
import '../services/email_otp_service.dart';
import '../services/local_notification_service.dart';
import '../services/phone_step_sensor_service.dart';
import '../services/user_service.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import 'health_repository.dart';

/// Result of registering a new account, including whether Firebase (or the
/// configured OTP backend) actually accepted the verification-email request.
class RegistrationResult {
  final User user;
  final bool verificationEmailSent;
  final String? verificationEmailError;

  const RegistrationResult({
    required this.user,
    required this.verificationEmailSent,
    this.verificationEmailError,
  });
}

/// Coordinates Firebase Authentication with Firestore user profile lifecycle.
class AuthRepository {
  AuthRepository._({
    AuthService? authService,
    UserService? userService,
    AccountDeletionService? deletionService,
  }) : _authServiceOverride = authService,
       _userServiceOverride = userService,
       _deletionServiceOverride = deletionService;

  static final AuthRepository instance = AuthRepository._();

  final AuthService? _authServiceOverride;
  final UserService? _userServiceOverride;
  final AccountDeletionService? _deletionServiceOverride;

  late final AuthService _authService = _authServiceOverride ?? AuthService();
  late final UserService _userService = _userServiceOverride ?? UserService();
  late final AccountDeletionService _deletionService =
      _deletionServiceOverride ?? AccountDeletionService();

  Future<RegistrationResult> Function(String fullName, String email, String password)?
      _testRegister;
  Future<User> Function(String email, String password)? _testLogin;
  Future<void> Function(String email)? _testPasswordReset;

  Future<void> Function(String uid)? _testCancelReminders;
  Future<void> Function()? _testResetStepSensor;
  Future<void> Function(String email, String password)? _testReauthenticate;
  Future<int> Function(String uid)? _testDeleteAllUserData;
  Future<void> Function(String email, String password)? _testDeleteAccount;

  User? get currentUser => _authService.currentUser;
  String? get currentUid => _authService.currentUid;
  Stream<User?> get authStateChanges => _authService.authStateChanges;

  String _ensureValidEmail(String email) {
    final trimmed = email.trim();
    final error = Validators.email(trimmed);
    if (error != null) {
      throw FormatException(error);
    }
    return trimmed;
  }

  /// Creates a real Firebase Auth account, writes `users/{uid}` in Firestore,
  /// dispatches a real 6-digit Email OTP when `EMAIL_OTP_BASE_URL` is configured
  /// (otherwise sends a Firebase verification link), and binds user streams.
  ///
  /// Throws [FormatException] before calling Firebase when [email] is invalid.
  Future<RegistrationResult> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final validEmail = _ensureValidEmail(email);
    final testFn = _testRegister;
    if (testFn != null) {
      return testFn(fullName, validEmail, password);
    }

    final credential = await _authService.registerWithEmail(
      fullName: fullName,
      email: validEmail,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Unable to create your account. Please try again.');
    }

    await _userService.createOrInitializeProfile(
      uid: user.uid,
      fullName: fullName,
      email: validEmail,
    );

    var verificationEmailSent = false;
    String? verificationEmailError;
    try {
      if (EmailOtpService.isConfigured) {
        final token = await user.getIdToken();
        if (token != null && token.isNotEmpty) {
          final result = await EmailOtpService.sendOtp(idToken: token);
          verificationEmailSent = result.sent || result.alreadyVerified;
          if (!verificationEmailSent) {
            verificationEmailError = result.message;
          }
        } else {
          verificationEmailError = 'Could not retrieve session token.';
        }
      } else {
        await _authService.sendEmailVerification();
        verificationEmailSent = true;
      }
    } catch (error) {
      verificationEmailError = error is EmailOtpException
          ? error.message
          : ErrorMessages.fromAuth(error);
    }

    HealthRepository.instance.bindUser(user.uid);
    return RegistrationResult(
      user: user,
      verificationEmailSent: verificationEmailSent,
      verificationEmailError: verificationEmailError,
    );
  }

  /// Signs in an existing account. Throws [FormatException] before calling
  /// Firebase when [email] is invalid.
  Future<User> login({
    required String email,
    required String password,
  }) async {
    final validEmail = _ensureValidEmail(email);
    final testFn = _testLogin;
    if (testFn != null) {
      return testFn(validEmail, password);
    }

    final credential = await _authService.signInWithEmail(
      email: validEmail,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Unable to sign in. Please try again.');
    }

    await _userService.createOrInitializeProfile(
      uid: user.uid,
      fullName: user.displayName ?? '',
      email: user.email ?? validEmail,
    );

    HealthRepository.instance.bindUser(user.uid);
    return user;
  }

  Future<SendOtpResult> sendEmailOtp() async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No signed-in user found.');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const EmailOtpException('Could not retrieve session token.');
    }
    return EmailOtpService.sendOtp(idToken: token);
  }

  Future<bool> verifyEmailOtp(String code) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw StateError('No signed-in user found.');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const EmailOtpException('Could not retrieve session token.');
    }
    final verified = await EmailOtpService.verifyOtp(
      idToken: token,
      code: code,
    );
    if (verified) {
      await user.reload();
      await user.getIdToken(true);
    }
    return verified;
  }

  Future<void> sendEmailVerification() => _authService.sendEmailVerification();
  Future<bool> checkEmailVerified() async {
    final verified = await _authService.checkEmailVerified();
    final user = _authService.currentUser;
    if (user != null && user.email != null && user.email!.trim().isNotEmpty) {
      try {
        await _userService.createOrInitializeProfile(
          uid: user.uid,
          fullName: user.displayName ?? '',
          email: user.email!,
        );
      } catch (_) {}
    }
    return verified;
  }
  Future<void> sendPasswordReset(String email) async {
    final validEmail = _ensureValidEmail(email);
    final testFn = _testPasswordReset;
    if (testFn != null) return testFn(validEmail);
    return _authService.sendPasswordResetEmail(validEmail);
  }

  Future<void> requestEmailChange(String newEmail) async {
    final validEmail = _ensureValidEmail(newEmail);
    return _authService.requestEmailChange(validEmail);
  }

  @visibleForTesting
  void overrideAuthActionsForTesting({
    Future<RegistrationResult> Function(String fullName, String email, String password)?
        onRegister,
    Future<User> Function(String email, String password)? onLogin,
    Future<void> Function(String email)? onPasswordReset,
    Future<void> Function(String uid)? onCancelReminders,
    Future<void> Function()? onResetStepSensor,
    Future<void> Function(String email, String password)? onReauthenticate,
    Future<int> Function(String uid)? onDeleteAllUserData,
    Future<void> Function(String email, String password)? onDeleteAccount,
  }) {
    _testRegister = onRegister;
    _testLogin = onLogin;
    _testPasswordReset = onPasswordReset;
    _testCancelReminders = onCancelReminders;
    _testResetStepSensor = onResetStepSensor;
    _testReauthenticate = onReauthenticate;
    _testDeleteAllUserData = onDeleteAllUserData;
    _testDeleteAccount = onDeleteAccount;
  }

  Future<void> _cleanupDeviceSession(String? uid) async {
    try {
      final testReset = _testResetStepSensor;
      if (testReset != null) {
        await testReset();
      } else {
        await PhoneStepSensorService.instance.resetForLogout();
      }
    } catch (_) {}
    try {
      final testCancel = _testCancelReminders;
      if (testCancel != null) {
        if (uid != null && uid.isNotEmpty) await testCancel(uid);
      } else {
        await LocalNotificationService.instance.cancelAllReminders(uid: uid);
      }
    } catch (_) {}
  }

  Future<void> logout() async {
    final previousUid = HealthRepository.instance.uid;
    HealthRepository.instance.clear();
    await _cleanupDeviceSession(previousUid);
    await _authService.signOut();
  }

  Future<void> deleteAccount({
    required String email,
    required String password,
    String? uidOverrideForTesting,
  }) async {
    final targetUid = uidOverrideForTesting ?? _authService.currentUser?.uid;
    if (targetUid == null || targetUid.isEmpty) {
      throw StateError('No signed-in user found.');
    }

    // 1. Reauthenticate FIRST so a wrong password never triggers data deletion
    //    or wipes scheduled reminders.
    final testReauth = _testReauthenticate;
    if (testReauth != null) {
      await testReauth(email, password);
    } else {
      await _authService.reauthenticate(email: email, password: password);
    }

    // 2. Delete Firestore subcollections and profile while still authorized.
    final testDelData = _testDeleteAllUserData;
    if (testDelData != null) {
      await testDelData(targetUid);
    } else {
      await _deletionService.deleteAllUserData(targetUid);
    }

    // 3. Delete the Firebase Authentication account.
    final testDelAcct = _testDeleteAccount;
    if (testDelAcct != null) {
      await testDelAcct(email, password);
    } else {
      await _authService.deleteCurrentAccount(
        email: email,
        password: password,
        alreadyReauthenticated: true,
      );
    }

    // 4. Only cancel local reminders and clear sensor state after deletion succeeds.
    await _cleanupDeviceSession(targetUid);
    HealthRepository.instance.clear();
  }
}
