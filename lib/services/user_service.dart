import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile_model.dart';

/// Handles Firestore reads and writes for user profile, goals, settings,
/// and the private emergency health card.
class UserService {
  final FirebaseFirestore _firestore;

  UserService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _emergencyDoc(String uid) =>
      _userDoc(uid).collection('emergency_card').doc('current');

  Stream<UserProfile?> watchProfile(String uid) {
    return _userDoc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return UserProfile.fromMap(uid, data);
    });
  }

  Future<UserProfile?> fetchProfile(String uid) async {
    final snapshot = await _userDoc(uid).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return UserProfile.fromMap(uid, data);
  }

  Future<void> createOrInitializeProfile({
    required String uid,
    required String fullName,
    required String email,
  }) async {
    final ref = _userDoc(uid);
    final trimmedEmail = email.trim();
    final existing = await ref.get();
    if (existing.exists) {
      final storedEmail = (existing.data()?['email'] as String? ?? '').trim();
      if (trimmedEmail.isNotEmpty &&
          storedEmail.toLowerCase() != trimmedEmail.toLowerCase()) {
        await ref.set({
          'email': trimmedEmail,
          'updatedAt': toUtcTimestamp(DateTime.now()),
        }, SetOptions(merge: true));
      }
      return;
    }

    final now = DateTime.now();
    final profile = UserProfile(
      uid: uid,
      fullName: fullName.trim(),
      email: trimmedEmail,
      createdAt: now,
      updatedAt: now,
    );
    await ref.set(profile.toMap());
  }

  Future<void> saveOnboardingSetup({
    required String uid,
    required int age,
    required double heightCm,
    required double weightKg,
    required String activityLevel,
    required List<String> selectedGoals,
  }) {
    final now = toUtcTimestamp(DateTime.now());
    return _userDoc(uid).set({
      'uid': uid,
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'startingWeightKg': weightKg,
      'activityLevel': activityLevel,
      'selectedGoals': selectedGoals,
      'onboardingCompleted': true,
      'updatedAt': now,
    }, SetOptions(merge: true));
  }

  Future<void> updateProfileFields({
    required String uid,
    String? fullName,
    int? age,
    double? heightCm,
    double? weightKg,
    double? startingWeightKg,
    String? activityLevel,
    List<String>? selectedGoals,
  }) {
    final payload = <String, dynamic>{
      'updatedAt': toUtcTimestamp(DateTime.now()),
    };
    if (fullName != null) payload['fullName'] = fullName.trim();
    if (age != null) payload['age'] = age;
    if (heightCm != null) payload['heightCm'] = heightCm;
    if (weightKg != null) payload['weightKg'] = weightKg;
    if (startingWeightKg != null) {
      payload['startingWeightKg'] = startingWeightKg;
    }
    if (activityLevel != null) payload['activityLevel'] = activityLevel;
    if (selectedGoals != null) payload['selectedGoals'] = selectedGoals;

    return _userDoc(uid).set(payload, SetOptions(merge: true));
  }

  Future<void> updateGoals(String uid, UserGoals goals) {
    return _userDoc(uid).set({
      'goals': goals.toMap(),
      'updatedAt': toUtcTimestamp(DateTime.now()),
    }, SetOptions(merge: true));
  }

  Future<void> updateSettings(String uid, UserSettings settings) {
    return _userDoc(uid).set({
      'settings': settings.toMap(),
      'updatedAt': toUtcTimestamp(DateTime.now()),
    }, SetOptions(merge: true));
  }

  Stream<EmergencyCard> watchEmergencyCard(String uid) {
    return _emergencyDoc(uid).snapshots().map((snapshot) {
      return EmergencyCard.fromMap(snapshot.data());
    });
  }

  Future<void> saveEmergencyCard(String uid, EmergencyCard card) {
    return _emergencyDoc(uid).set(
      {
        ...card.toMap(),
        'uid': uid,
      },
      SetOptions(merge: true),
    );
  }
}
