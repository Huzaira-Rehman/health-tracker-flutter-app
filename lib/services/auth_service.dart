import 'package:firebase_auth/firebase_auth.dart';

import '../utils/validators.dart';

/// Thin wrapper over Firebase Authentication.
/// Performs real Firebase Auth operations with no mock/hardcoded credentials.
class AuthService {
  final FirebaseAuth _auth;

  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  String? get currentUid => _auth.currentUser?.uid;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  String _validatedEmail(String email) {
    final trimmed = email.trim();
    final error = Validators.email(trimmed);
    if (error != null) {
      throw FormatException(error);
    }
    return trimmed;
  }

  Future<UserCredential> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final validEmail = _validatedEmail(email);
    final credential = await _auth.createUserWithEmailAndPassword(
      email: validEmail,
      password: password,
    );

    if (fullName.trim().isNotEmpty) {
      await credential.user?.updateDisplayName(fullName.trim());
    }

    return credential;
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) {
    final validEmail = _validatedEmail(email);
    return _auth.signInWithEmailAndPassword(
      email: validEmail,
      password: password,
    );
  }

  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in user found.');
    }
    if (!user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  Future<bool> checkEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> sendPasswordResetEmail(String email) {
    final validEmail = _validatedEmail(email);
    return _auth.sendPasswordResetEmail(email: validEmail);
  }

  /// Sends a verification link to [newEmail] before updating the user's
  /// Firebase Auth email address (safer than direct overwrite).
  Future<void> requestEmailChange(String newEmail) async {
    final validEmail = _validatedEmail(newEmail);
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in user found.');
    }
    await user.verifyBeforeUpdateEmail(validEmail);
  }

  Future<void> signOut() {
    return _auth.signOut();
  }

  Future<void> reauthenticate({
    required String email,
    required String password,
  }) async {
    final validEmail = _validatedEmail(email);
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in user found.');
    }
    final credential = EmailAuthProvider.credential(
      email: validEmail,
      password: password,
    );
    await user.reauthenticateWithCredential(credential);
  }

  Future<void> deleteCurrentAccount({
    required String email,
    required String password,
    bool alreadyReauthenticated = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed-in user found.');
    }
    if (!alreadyReauthenticated) {
      await reauthenticate(email: email, password: password);
    }
    await user.delete();
  }
}
