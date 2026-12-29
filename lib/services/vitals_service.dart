import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_records.dart';
import '../utils/date_utils.dart';

/// Firestore service for vitals measurements (heart rate, blood pressure,
/// blood glucose, blood oxygen, body temperature, and weight).
class VitalsService {
  final FirebaseFirestore _firestore;

  VitalsService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _vitalsCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('vitals');

  Stream<List<VitalRecord>> watchAllVitals(String uid, {int limit = 1000}) {
    return _vitalsCol(uid)
        .orderBy('recordedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => VitalRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<VitalRecord> addVital({
    required String uid,
    required String type,
    required double value,
    double? secondaryValue,
    required String unit,
    String? context,
    String? notes,
    DateTime? recordedAt,
  }) async {
    final when = recordedAt ?? DateTime.now();
    final docRef = _vitalsCol(uid).doc();
    final record = VitalRecord(
      id: docRef.id,
      uid: uid,
      type: type,
      value: value,
      secondaryValue: secondaryValue,
      unit: unit,
      context: context,
      notes: notes?.trim(),
      dateKey: HealthDateUtils.dateKey(when),
      recordedAt: when,
      updatedAt: DateTime.now(),
    );
    await docRef.set(record.toMap());
    return record;
  }

  Future<void> deleteVital(String uid, String id) {
    return _vitalsCol(uid).doc(id).delete();
  }
}
