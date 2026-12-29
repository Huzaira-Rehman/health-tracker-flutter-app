import 'package:flutter/foundation.dart';

import 'health_records.dart';

class Medicine {
  final String docId;
  final int id;
  final String name;
  final String dosage;
  final String type;
  final String time;
  final String instruction;
  final DateTime createdAt;
  final List<String> takenDates;
  bool taken;

  Medicine({
    this.docId = '',
    required this.id,
    required this.name,
    required this.dosage,
    required this.type,
    required this.time,
    required this.instruction,
    required this.createdAt,
    this.takenDates = const [],
    this.taken = false,
  });

  MedicineRecord toRecord(String uid) => MedicineRecord(
    id: docId,
    uid: uid,
    name: name,
    dosage: dosage,
    type: type,
    time: time,
    instruction: instruction,
    takenDates: takenDates,
    createdAt: createdAt,
    updatedAt: DateTime.now(),
  );
}

/// Reactive facade synced from Firestore via `HealthRepository`.
/// Starts empty when no medicines exist (no fake demo data).
class MedicineData {
  static final ValueNotifier<List<Medicine>> medicines =
      ValueNotifier<List<Medicine>>(const []);

  static void syncFromRepository(
    List<MedicineRecord> records, {
    required String todayKey,
  }) {
    medicines.value = [
      for (var i = 0; i < records.length; i++)
        Medicine(
          docId: records[i].id,
          id: i + 1,
          name: records[i].name,
          dosage: records[i].dosage,
          type: records[i].type,
          time: records[i].time,
          instruction: records[i].instruction,
          createdAt: records[i].createdAt,
          takenDates: records[i].takenDates,
          taken: records[i].isTakenOn(todayKey),
        ),
    ];
  }

  static Medicine? findById(int id) {
    for (final m in medicines.value) {
      if (m.id == id) return m;
    }
    return null;
  }
}
