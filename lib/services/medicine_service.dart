import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_records.dart';
import '../utils/date_utils.dart';

/// Firestore service for user-entered medicines and daily dose logs.
class MedicineService {
  final FirebaseFirestore _firestore;

  MedicineService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _medsCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('medicines');

  Stream<List<MedicineRecord>> watchMedicines(String uid) {
    return _medsCol(uid)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => MedicineRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<MedicineRecord> addMedicine({
    required String uid,
    required String name,
    required String dosage,
    required String type,
    required String time,
    required String instruction,
  }) async {
    final now = DateTime.now();
    final docRef = _medsCol(uid).doc();
    final record = MedicineRecord(
      id: docRef.id,
      uid: uid,
      name: name.trim(),
      dosage: dosage.trim(),
      type: type,
      time: time,
      instruction: instruction.trim().isEmpty
          ? 'No special instructions'
          : instruction.trim(),
      takenDates: const [],
      active: true,
      createdAt: now,
      updatedAt: now,
    );
    await docRef.set(record.toMap());
    return record;
  }

  Future<void> updateMedicine({
    required String uid,
    required String id,
    required String name,
    required String dosage,
    required String type,
    required String time,
    required String instruction,
  }) {
    return _medsCol(uid).doc(id).update({
      'name': name.trim(),
      'dosage': dosage.trim(),
      'type': type,
      'time': time,
      'instruction': instruction.trim().isEmpty
          ? 'No special instructions'
          : instruction.trim(),
      'updatedAt': Timestamp.fromDate(DateTime.now().toUtc()),
    });
  }

  Future<void> toggleTakenForDate({
    required String uid,
    required MedicineRecord medicine,
    String? dateKey,
  }) {
    final key = dateKey ?? HealthDateUtils.todayKey;
    final alreadyTaken = medicine.takenDates.contains(key);
    return _medsCol(uid).doc(medicine.id).update({
      'takenDates': alreadyTaken
          ? FieldValue.arrayRemove([key])
          : FieldValue.arrayUnion([key]),
      'updatedAt': Timestamp.fromDate(DateTime.now().toUtc()),
    });
  }

  Future<void> deleteMedicine(String uid, String id) {
    return _medsCol(uid).doc(id).delete();
  }
}
