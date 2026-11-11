
import 'package:flutter/foundation.dart';

class Medicine {
  final int id;
  final String name;
  final String dosage;
  final String type;
  final String time;
  final String instruction;
  final DateTime createdAt;
  bool taken;

  Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.type,
    required this.time,
    required this.instruction,
    required this.createdAt,
    this.taken = false,
  });
}

class MedicineData {
  static int _nextId = 4;

  static final ValueNotifier<List<Medicine>> medicines =
  ValueNotifier([
    Medicine(
      id: 1,
      name: 'Vitamin D',
      dosage: '1000 IU',
      type: 'Tablet',
      time: '08:00 AM',
      instruction: 'After breakfast',
      createdAt: DateTime.now(),
      taken: true,
    ),
    Medicine(
      id: 2,
      name: 'Vitamin C',
      dosage: '500 mg',
      type: 'Tablet',
      time: '01:00 PM',
      instruction: 'After lunch',
      createdAt: DateTime.now(),
    ),
    Medicine(
      id: 3,
      name: 'Multivitamin',
      dosage: '1 tablet',
      type: 'Capsule',
      time: '08:00 PM',
      instruction: 'After dinner',
      createdAt: DateTime.now(),
    ),
  ]);

  static void addMedicine({
    required String name,
    required String dosage,
    required String type,
    required String time,
    required String instruction,
  }) {
    medicines.value = [
      ...medicines.value,
      Medicine(
        id: _nextId++,
        name: name,
        dosage: dosage,
        type: type,
        time: time,
        instruction: instruction,
        createdAt: DateTime.now(),
      ),
    ];
  }

  static void updateMedicine({
    required int id,
    required String name,
    required String dosage,
    required String type,
    required String time,
    required String instruction,
  }) {
    medicines.value = medicines.value.map((medicine) {
      if (medicine.id == id) {
        return Medicine(
          id: medicine.id,
          name: name,
          dosage: dosage,
          type: type,
          time: time,
          instruction: instruction,
          createdAt: medicine.createdAt,
          taken: medicine.taken,
        );
      }
      return medicine;
    }).toList();
  }

  static void deleteMedicine(int id) {
    medicines.value = medicines.value
        .where((medicine) => medicine.id != id)
        .toList();
  }

  static void toggleTaken(int id) {
    medicines.value = medicines.value.map((medicine) {
      if (medicine.id == id) {
        return Medicine(
          id: medicine.id,
          name: medicine.name,
          dosage: medicine.dosage,
          type: medicine.type,
          time: medicine.time,
          instruction: medicine.instruction,
          createdAt: medicine.createdAt,
          taken: !medicine.taken,
        );
      }
      return medicine;
    }).toList();
  }
}
