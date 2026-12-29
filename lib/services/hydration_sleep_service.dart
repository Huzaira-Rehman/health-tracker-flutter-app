import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_records.dart';
import '../utils/date_utils.dart';

/// Firestore service for hydration entries and sleep records.
class HydrationSleepService {
  final FirebaseFirestore _firestore;

  HydrationSleepService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _waterCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('water_entries');

  CollectionReference<Map<String, dynamic>> _sleepCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('sleep_records');

  Stream<List<WaterEntry>> watchWaterEntries(String uid, {int limit = 250}) {
    return _waterCol(uid)
        .orderBy('recordedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => WaterEntry.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<WaterEntry> addWater({
    required String uid,
    required int amountMl,
    DateTime? recordedAt,
  }) async {
    if (amountMl <= 0 || amountMl > 10000) {
      throw ArgumentError('Water amount must be between 1 and 10,000 ml.');
    }
    final when = recordedAt ?? DateTime.now();
    final docRef = _waterCol(uid).doc();
    final entry = WaterEntry(
      id: docRef.id,
      uid: uid,
      amountMl: amountMl,
      dateKey: HealthDateUtils.dateKey(when),
      recordedAt: when,
      updatedAt: DateTime.now(),
    );
    await docRef.set(entry.toMap());
    return entry;
  }

  Future<void> deleteWaterEntry(String uid, String id) {
    return _waterCol(uid).doc(id).delete();
  }

  Stream<List<SleepRecord>> watchSleepRecords(String uid, {int limit = 100}) {
    return _sleepCol(uid)
        .orderBy('recordedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => SleepRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<SleepRecord> saveSleep({
    required String uid,
    required int bedtimeHour,
    required int bedtimeMinute,
    required int wakeHour,
    required int wakeMinute,
    String? notes,
    DateTime? recordedAt,
  }) async {
    final duration = HealthDateUtils.calculateSleepHours(
      bedtimeHour: bedtimeHour,
      bedtimeMinute: bedtimeMinute,
      wakeHour: wakeHour,
      wakeMinute: wakeMinute,
    );
    if (duration <= 0 || duration > 24) {
      throw ArgumentError('Sleep duration must be between 0 and 24 hours.');
    }
    final when = recordedAt ?? DateTime.now();
    final dateKey = HealthDateUtils.dateKey(when);
    final docRef = _sleepCol(uid).doc(dateKey);
    final record = SleepRecord(
      id: docRef.id,
      uid: uid,
      bedtimeHour: bedtimeHour,
      bedtimeMinute: bedtimeMinute,
      wakeHour: wakeHour,
      wakeMinute: wakeMinute,
      durationHours: double.parse(duration.toStringAsFixed(2)),
      notes: notes?.trim(),
      dateKey: dateKey,
      recordedAt: when,
      updatedAt: DateTime.now(),
    );
    await docRef.set(record.toMap(), SetOptions(merge: true));
    return record;
  }

  Future<void> deleteSleepRecord(String uid, String id) {
    return _sleepCol(uid).doc(id).delete();
  }
}
