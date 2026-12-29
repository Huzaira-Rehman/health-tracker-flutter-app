import 'package:cloud_firestore/cloud_firestore.dart';

/// Deletes all user-owned Firestore documents under `users/{uid}` using
/// safe batched deletes before deleting the Firebase Authentication account.
class AccountDeletionService {
  final FirebaseFirestore _firestore;

  AccountDeletionService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Exact list of subcollections under `users/{uid}` used by Health Tracker.
  static const List<String> userSubcollections = [
    'emergency_card',
    'steps',
    'workouts',
    'food_entries',
    'water_entries',
    'sleep_records',
    'vitals',
    'medicines',
    'mood_records',
    'symptom_records',
    'notifications',
    'food_analysis_history',
  ];

  /// Deletes all documents in every subcollection for [uid], then deletes
  /// `users/{uid}`. Returns the number of deleted documents.
  Future<int> deleteAllUserData(String uid) async {
    if (uid.trim().isEmpty) {
      throw ArgumentError('A valid user UID is required for deletion.');
    }

    final userRef = _firestore.collection('users').doc(uid);
    var deletedCount = 0;

    for (final name in userSubcollections) {
      final colRef = userRef.collection(name);
      while (true) {
        final snapshot = await colRef.limit(400).get();
        if (snapshot.docs.isEmpty) break;

        final batch = _firestore.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
        deletedCount += snapshot.docs.length;
      }
    }

    await userRef.delete();
    deletedCount++;
    return deletedCount;
  }
}
