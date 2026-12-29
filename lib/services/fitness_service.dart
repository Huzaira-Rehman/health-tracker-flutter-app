import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_records.dart';
import '../utils/date_utils.dart';

/// Firestore service for steps and workout history.
class FitnessService {
  final FirebaseFirestore _firestore;

  FitnessService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _stepsCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('steps');

  CollectionReference<Map<String, dynamic>> _workoutsCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('workouts');

  Stream<List<StepRecord>> watchSteps(String uid, {int limit = 120}) {
    return _stepsCol(uid)
        .orderBy('recordedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => StepRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<StepRecord> addSteps({
    required String uid,
    required int steps,
    DateTime? recordedAt,
    String? notes,
  }) async {
    if (steps <= 0 || steps > 200000) {
      throw ArgumentError('Steps must be between 1 and 200,000.');
    }
    final now = recordedAt ?? DateTime.now();
    final docRef = _stepsCol(uid).doc();
    final record = StepRecord(
      id: docRef.id,
      uid: uid,
      steps: steps,
      dateKey: HealthDateUtils.dateKey(now),
      notes: notes?.trim(),
      recordedAt: now,
      updatedAt: DateTime.now(),
    );
    await docRef.set(record.toMap());
    return record;
  }

  Future<void> deleteStepRecord(String uid, String id) {
    return _stepsCol(uid).doc(id).delete();
  }

  Stream<List<WorkoutRecord>> watchWorkouts(String uid, {int limit = 100}) {
    return _workoutsCol(uid)
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => WorkoutRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<WorkoutRecord> saveWorkout({
    required String uid,
    required String title,
    required String category,
    required int durationMinutes,
    int? caloriesBurned,
    List<String> exercisesCompleted = const [],
    String? notes,
    DateTime? startedAt,
    DateTime? endedAt,
  }) async {
    final end = endedAt ?? DateTime.now();
    final start =
        startedAt ?? end.subtract(Duration(minutes: durationMinutes));
    final docRef = _workoutsCol(uid).doc();
    final now = DateTime.now();
    final record = WorkoutRecord(
      id: docRef.id,
      uid: uid,
      title: title,
      category: category,
      durationMinutes: durationMinutes < 0 ? 0 : durationMinutes,
      caloriesBurned: caloriesBurned,
      exercisesCompleted: exercisesCompleted,
      notes: notes?.trim(),
      startedAt: start,
      endedAt: end,
      dateKey: HealthDateUtils.dateKey(end),
      createdAt: now,
      updatedAt: now,
    );
    await docRef.set(record.toMap());
    return record;
  }

  Future<void> deleteWorkout(String uid, String id) {
    return _workoutsCol(uid).doc(id).delete();
  }
}
