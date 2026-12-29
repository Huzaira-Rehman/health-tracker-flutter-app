import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_records.dart';
import '../utils/date_utils.dart';

/// Firestore service for mood check-ins, symptom logs, and saved notifications.
class WellbeingService {
  final FirebaseFirestore _firestore;

  WellbeingService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _moodCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('mood_records');

  CollectionReference<Map<String, dynamic>> _symptomCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('symptom_records');

  CollectionReference<Map<String, dynamic>> _notifCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('notifications');

  // --- Mood ---
  Stream<List<MoodRecord>> watchMoodRecords(String uid, {int limit = 100}) {
    return _moodCol(uid)
        .orderBy('recordedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => MoodRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<MoodRecord> saveMood({
    required String uid,
    required int moodValue,
    required String label,
    required List<String> factors,
    required String notes,
    DateTime? recordedAt,
  }) async {
    final when = recordedAt ?? DateTime.now();
    final dateKey = HealthDateUtils.dateKey(when);
    final docRef = _moodCol(uid).doc(dateKey);
    final record = MoodRecord(
      id: docRef.id,
      uid: uid,
      moodValue: moodValue.clamp(1, 5),
      label: label,
      factors: factors,
      notes: notes.trim(),
      dateKey: dateKey,
      recordedAt: when,
      updatedAt: DateTime.now(),
    );
    await docRef.set(record.toMap(), SetOptions(merge: true));
    return record;
  }

  Future<void> deleteMood(String uid, String id) {
    return _moodCol(uid).doc(id).delete();
  }

  // --- Symptoms ---
  Stream<List<SymptomRecord>> watchSymptomRecords(
    String uid, {
    int limit = 100,
  }) {
    return _symptomCol(uid)
        .orderBy('recordedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => SymptomRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<SymptomRecord> addSymptom({
    required String uid,
    required String symptom,
    required int severity,
    required String duration,
    required String notes,
    DateTime? recordedAt,
  }) async {
    final when = recordedAt ?? DateTime.now();
    final docRef = _symptomCol(uid).doc();
    final record = SymptomRecord(
      id: docRef.id,
      uid: uid,
      symptom: symptom,
      severity: severity.clamp(1, 5),
      duration: duration,
      notes: notes.trim(),
      dateKey: HealthDateUtils.dateKey(when),
      recordedAt: when,
      updatedAt: DateTime.now(),
    );
    await docRef.set(record.toMap());
    return record;
  }

  Future<void> deleteSymptom(String uid, String id) {
    return _symptomCol(uid).doc(id).delete();
  }

  // --- Notifications ---
  Stream<List<AppNotificationItem>> watchNotifications(String uid) {
    // Stream without server-side `orderBy('createdAt')` so documents missing
    // `createdAt` are never silently excluded by Firestore; sort newest-first
    // and deduplicate by document ID on the client.
    return _notifCol(uid).snapshots().map((snap) {
      final byId = <String, AppNotificationItem>{};
      for (final doc in snap.docs) {
        final item = AppNotificationItem.fromMap(doc.id, doc.data());
        byId[doc.id] = item;
      }
      final list = byId.values.toList()
        ..sort((a, b) {
          final cmp = b.createdAt.compareTo(a.createdAt);
          if (cmp != 0) return cmp;
          return b.id.compareTo(a.id);
        });
      return list.length > 100 ? list.sublist(0, 100) : list;
    });
  }

  /// Persists a notification under `users/{uid}/notifications`.
  ///
  /// When [id] is provided (for deterministic deduplication of local reminders
  /// or push messages), the document is only created if it does not already
  /// exist, ensuring refreshes/restarts never duplicate it or reset its read
  /// status back to unread. Returns `true` if a new document was created.
  Future<bool> persistNotification({
    required String uid,
    String? id,
    required String title,
    required String message,
    required String type,
    DateTime? createdAt,
    bool unread = true,
  }) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) {
      throw ArgumentError('A valid user UID is required to save notifications.');
    }
    final cleanId = id?.trim();
    final docRef = (cleanId != null && cleanId.isNotEmpty)
        ? _notifCol(trimmedUid).doc(cleanId)
        : _notifCol(trimmedUid).doc();

    if (cleanId != null && cleanId.isNotEmpty) {
      final existing = await docRef.get();
      if (existing.exists) {
        return false;
      }
    }

    final item = AppNotificationItem(
      id: docRef.id,
      uid: trimmedUid,
      title: title.trim(),
      message: message.trim(),
      type: type.trim().isEmpty ? 'steps' : type.trim(),
      unread: unread,
      createdAt: createdAt ?? DateTime.now(),
    );
    await docRef.set(item.toMap());
    return true;
  }

  Future<void> addNotification({
    required String uid,
    required String title,
    required String message,
    required String type,
    String? id,
    DateTime? createdAt,
  }) {
    return persistNotification(
      uid: uid,
      id: id,
      title: title,
      message: message,
      type: type,
      createdAt: createdAt,
    );
  }

  Future<void> markNotificationRead(String uid, String id) {
    return _notifCol(uid).doc(id).update({'unread': false});
  }

  Future<void> markAllNotificationsRead(
    String uid,
    List<AppNotificationItem> items,
  ) async {
    final unread = items.where((e) => e.unread).toList();
    if (unread.isEmpty) return;
    const chunkSize = 400;
    for (var i = 0; i < unread.length; i += chunkSize) {
      final end = (i + chunkSize < unread.length) ? i + chunkSize : unread.length;
      final batch = _firestore.batch();
      for (final item in unread.sublist(i, end)) {
        batch.update(_notifCol(uid).doc(item.id), {'unread': false});
      }
      await batch.commit();
    }
  }

  Future<void> deleteNotification(String uid, String id) {
    return _notifCol(uid).doc(id).delete();
  }

  Future<void> clearAllNotifications(
    String uid,
    List<AppNotificationItem> items,
  ) async {
    if (items.isEmpty) return;
    const chunkSize = 400;
    for (var i = 0; i < items.length; i += chunkSize) {
      final end = (i + chunkSize < items.length) ? i + chunkSize : items.length;
      final batch = _firestore.batch();
      for (final item in items.sublist(i, end)) {
        batch.delete(_notifCol(uid).doc(item.id));
      }
      await batch.commit();
    }
  }
}
