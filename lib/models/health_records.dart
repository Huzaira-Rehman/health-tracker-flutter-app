import 'user_profile_model.dart';

class StepRecord {
  final String id;
  final String uid;
  final int steps;
  final String dateKey;
  final String? notes;
  final DateTime recordedAt;
  final DateTime updatedAt;

  const StepRecord({
    required this.id,
    required this.uid,
    required this.steps,
    required this.dateKey,
    this.notes,
    required this.recordedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'steps': steps,
    'dateKey': dateKey,
    'notes': notes,
    'recordedAt': toUtcTimestamp(recordedAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory StepRecord.fromMap(String id, Map<String, dynamic> map) {
    return StepRecord(
      id: id,
      uid: map['uid'] as String? ?? '',
      steps: (map['steps'] as num?)?.toInt() ?? 0,
      dateKey: map['dateKey'] as String? ?? '',
      notes: map['notes'] as String?,
      recordedAt: parseFirestoreDate(map['recordedAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

class WorkoutRecord {
  final String id;
  final String uid;
  final String title;
  final String category;
  final int durationMinutes;
  final int? caloriesBurned;
  final List<String> exercisesCompleted;
  final String? notes;
  final DateTime startedAt;
  final DateTime endedAt;
  final String dateKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  const WorkoutRecord({
    required this.id,
    required this.uid,
    required this.title,
    required this.category,
    required this.durationMinutes,
    this.caloriesBurned,
    this.exercisesCompleted = const [],
    this.notes,
    required this.startedAt,
    required this.endedAt,
    required this.dateKey,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'title': title,
    'category': category,
    'durationMinutes': durationMinutes,
    'caloriesBurned': caloriesBurned,
    'exercisesCompleted': exercisesCompleted,
    'notes': notes,
    'startedAt': toUtcTimestamp(startedAt),
    'endedAt': toUtcTimestamp(endedAt),
    'dateKey': dateKey,
    'createdAt': toUtcTimestamp(createdAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory WorkoutRecord.fromMap(String id, Map<String, dynamic> map) {
    final exRaw = map['exercisesCompleted'];
    return WorkoutRecord(
      id: id,
      uid: map['uid'] as String? ?? '',
      title: map['title'] as String? ?? 'Workout',
      category: map['category'] as String? ?? 'Strength',
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 0,
      caloriesBurned: (map['caloriesBurned'] as num?)?.toInt(),
      exercisesCompleted: exRaw is List
          ? exRaw.map((e) => e.toString()).toList()
          : const [],
      notes: map['notes'] as String?,
      startedAt: parseFirestoreDate(map['startedAt']),
      endedAt: parseFirestoreDate(map['endedAt']),
      dateKey: map['dateKey'] as String? ?? '',
      createdAt: parseFirestoreDate(map['createdAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

class FoodEntry {
  final String id;
  final String uid;
  final String name;
  final String servingSize;
  final String mealType;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final double sugarG;
  final String dateKey;
  final DateTime recordedAt;
  final DateTime updatedAt;

  const FoodEntry({
    required this.id,
    required this.uid,
    required this.name,
    required this.servingSize,
    required this.mealType,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.fiberG = 0,
    this.sugarG = 0,
    required this.dateKey,
    required this.recordedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name.trim(),
    'servingSize': servingSize.trim(),
    'mealType': mealType,
    'calories': calories,
    'proteinG': proteinG,
    'carbsG': carbsG,
    'fatG': fatG,
    'fiberG': fiberG,
    'sugarG': sugarG,
    'dateKey': dateKey,
    'recordedAt': toUtcTimestamp(recordedAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory FoodEntry.fromMap(String id, Map<String, dynamic> map) {
    return FoodEntry(
      id: id,
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      servingSize: map['servingSize'] as String? ?? '',
      mealType: map['mealType'] as String? ?? 'Lunch',
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      proteinG: (map['proteinG'] as num?)?.toDouble() ?? 0,
      carbsG: (map['carbsG'] as num?)?.toDouble() ?? 0,
      fatG: (map['fatG'] as num?)?.toDouble() ?? 0,
      fiberG: (map['fiberG'] as num?)?.toDouble() ?? 0,
      sugarG: (map['sugarG'] as num?)?.toDouble() ?? 0,
      dateKey: map['dateKey'] as String? ?? '',
      recordedAt: parseFirestoreDate(map['recordedAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

class WaterEntry {
  final String id;
  final String uid;
  final int amountMl;
  final String dateKey;
  final DateTime recordedAt;
  final DateTime updatedAt;

  const WaterEntry({
    required this.id,
    required this.uid,
    required this.amountMl,
    required this.dateKey,
    required this.recordedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'amountMl': amountMl,
    'unit': 'ml',
    'dateKey': dateKey,
    'recordedAt': toUtcTimestamp(recordedAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory WaterEntry.fromMap(String id, Map<String, dynamic> map) {
    return WaterEntry(
      id: id,
      uid: map['uid'] as String? ?? '',
      amountMl: (map['amountMl'] as num?)?.toInt() ?? 0,
      dateKey: map['dateKey'] as String? ?? '',
      recordedAt: parseFirestoreDate(map['recordedAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

class SleepRecord {
  final String id;
  final String uid;
  final int bedtimeHour;
  final int bedtimeMinute;
  final int wakeHour;
  final int wakeMinute;
  final double durationHours;
  final String? notes;
  final String dateKey;
  final DateTime recordedAt;
  final DateTime updatedAt;

  const SleepRecord({
    required this.id,
    required this.uid,
    required this.bedtimeHour,
    required this.bedtimeMinute,
    required this.wakeHour,
    required this.wakeMinute,
    required this.durationHours,
    this.notes,
    required this.dateKey,
    required this.recordedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'bedtimeHour': bedtimeHour,
    'bedtimeMinute': bedtimeMinute,
    'wakeHour': wakeHour,
    'wakeMinute': wakeMinute,
    'durationHours': durationHours,
    'notes': notes,
    'dateKey': dateKey,
    'recordedAt': toUtcTimestamp(recordedAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory SleepRecord.fromMap(String id, Map<String, dynamic> map) {
    return SleepRecord(
      id: id,
      uid: map['uid'] as String? ?? '',
      bedtimeHour: (map['bedtimeHour'] as num?)?.toInt() ?? 23,
      bedtimeMinute: (map['bedtimeMinute'] as num?)?.toInt() ?? 0,
      wakeHour: (map['wakeHour'] as num?)?.toInt() ?? 7,
      wakeMinute: (map['wakeMinute'] as num?)?.toInt() ?? 0,
      durationHours: (map['durationHours'] as num?)?.toDouble() ?? 0,
      notes: map['notes'] as String?,
      dateKey: map['dateKey'] as String? ?? '',
      recordedAt: parseFirestoreDate(map['recordedAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

/// Supported vital types stored in `users/{uid}/vitals`.
class VitalType {
  VitalType._();
  static const String heartRate = 'heart_rate';
  static const String bloodPressure = 'blood_pressure';
  static const String bloodGlucose = 'blood_glucose';
  static const String bloodOxygen = 'blood_oxygen';
  static const String bodyTemperature = 'body_temperature';
  static const String weight = 'weight';
}

class VitalRecord {
  final String id;
  final String uid;
  final String type;
  final double value;
  final double? secondaryValue; // diastolic for blood pressure
  final String unit;
  final String? context; // e.g., Fasting, Before meal, After meal, Random
  final String? notes;
  final String dateKey;
  final DateTime recordedAt;
  final DateTime updatedAt;

  const VitalRecord({
    required this.id,
    required this.uid,
    required this.type,
    required this.value,
    this.secondaryValue,
    required this.unit,
    this.context,
    this.notes,
    required this.dateKey,
    required this.recordedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'type': type,
    'value': value,
    'secondaryValue': secondaryValue,
    'unit': unit,
    'context': context,
    'notes': notes,
    'dateKey': dateKey,
    'recordedAt': toUtcTimestamp(recordedAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory VitalRecord.fromMap(String id, Map<String, dynamic> map) {
    return VitalRecord(
      id: id,
      uid: map['uid'] as String? ?? '',
      type: map['type'] as String? ?? '',
      value: (map['value'] as num?)?.toDouble() ?? 0,
      secondaryValue: (map['secondaryValue'] as num?)?.toDouble(),
      unit: map['unit'] as String? ?? '',
      context: map['context'] as String?,
      notes: map['notes'] as String?,
      dateKey: map['dateKey'] as String? ?? '',
      recordedAt: parseFirestoreDate(map['recordedAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

class MedicineRecord {
  final String id;
  final String uid;
  final String name;
  final String dosage;
  final String type;
  final String time;
  final String instruction;
  final List<String> takenDates;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MedicineRecord({
    required this.id,
    required this.uid,
    required this.name,
    required this.dosage,
    required this.type,
    required this.time,
    required this.instruction,
    this.takenDates = const [],
    this.active = true,
    required this.createdAt,
    required this.updatedAt,
  });

  bool isTakenOn(String dateKey) => takenDates.contains(dateKey);

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name.trim(),
    'dosage': dosage.trim(),
    'type': type,
    'time': time,
    'instruction': instruction.trim(),
    'takenDates': takenDates,
    'active': active,
    'createdAt': toUtcTimestamp(createdAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory MedicineRecord.fromMap(String id, Map<String, dynamic> map) {
    final tdRaw = map['takenDates'];
    return MedicineRecord(
      id: id,
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      dosage: map['dosage'] as String? ?? '',
      type: map['type'] as String? ?? 'Tablet',
      time: map['time'] as String? ?? '08:00 AM',
      instruction: map['instruction'] as String? ?? 'No special instructions',
      takenDates: tdRaw is List
          ? tdRaw.map((e) => e.toString()).toList()
          : const [],
      active: map['active'] as bool? ?? true,
      createdAt: parseFirestoreDate(map['createdAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

class MoodRecord {
  final String id;
  final String uid;
  final int moodValue; // 1=Great, 2=Good, 3=Okay, 4=Low, 5=Bad
  final String label;
  final List<String> factors;
  final String notes;
  final String dateKey;
  final DateTime recordedAt;
  final DateTime updatedAt;

  const MoodRecord({
    required this.id,
    required this.uid,
    required this.moodValue,
    required this.label,
    this.factors = const [],
    this.notes = '',
    required this.dateKey,
    required this.recordedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'moodValue': moodValue,
    'label': label,
    'factors': factors,
    'notes': notes.trim(),
    'dateKey': dateKey,
    'recordedAt': toUtcTimestamp(recordedAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory MoodRecord.fromMap(String id, Map<String, dynamic> map) {
    final factorsRaw = map['factors'];
    return MoodRecord(
      id: id,
      uid: map['uid'] as String? ?? '',
      moodValue: (map['moodValue'] as num?)?.toInt() ?? 3,
      label: map['label'] as String? ?? 'Okay',
      factors: factorsRaw is List
          ? factorsRaw.map((e) => e.toString()).toList()
          : const [],
      notes: map['notes'] as String? ?? '',
      dateKey: map['dateKey'] as String? ?? '',
      recordedAt: parseFirestoreDate(map['recordedAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

class SymptomRecord {
  final String id;
  final String uid;
  final String symptom;
  final int severity; // 1..5
  final String duration;
  final String notes;
  final String dateKey;
  final DateTime recordedAt;
  final DateTime updatedAt;

  const SymptomRecord({
    required this.id,
    required this.uid,
    required this.symptom,
    required this.severity,
    required this.duration,
    this.notes = '',
    required this.dateKey,
    required this.recordedAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'symptom': symptom,
    'severity': severity,
    'duration': duration,
    'notes': notes.trim(),
    'dateKey': dateKey,
    'recordedAt': toUtcTimestamp(recordedAt),
    'updatedAt': toUtcTimestamp(updatedAt),
  };

  factory SymptomRecord.fromMap(String id, Map<String, dynamic> map) {
    return SymptomRecord(
      id: id,
      uid: map['uid'] as String? ?? '',
      symptom: map['symptom'] as String? ?? '',
      severity: (map['severity'] as num?)?.toInt() ?? 1,
      duration: map['duration'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      dateKey: map['dateKey'] as String? ?? '',
      recordedAt: parseFirestoreDate(map['recordedAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}

class AppNotificationItem {
  final String id;
  final String uid;
  final String title;
  final String message;
  final String type; // water, medicine, steps, sleep, workout
  final bool unread;
  final DateTime createdAt;

  const AppNotificationItem({
    required this.id,
    required this.uid,
    required this.title,
    required this.message,
    required this.type,
    required this.unread,
    required this.createdAt,
  });

  AppNotificationItem copyWith({
    String? id,
    String? uid,
    String? title,
    String? message,
    String? type,
    bool? unread,
    DateTime? createdAt,
  }) {
    return AppNotificationItem(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      unread: unread ?? this.unread,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'title': title,
    'message': message,
    'type': type,
    'unread': unread,
    'createdAt': toUtcTimestamp(createdAt),
  };

  factory AppNotificationItem.fromMap(String id, Map<String, dynamic> map) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return AppNotificationItem(
      id: id,
      uid: map['uid'] as String? ?? '',
      title: map['title'] as String? ?? '',
      message: map['message'] as String? ?? '',
      type: map['type'] as String? ?? 'steps',
      unread: map['unread'] as bool? ?? true,
      createdAt: map['createdAt'] != null
          ? parseFirestoreDate(map['createdAt'], epoch)
          : epoch,
    );
  }
}

class FoodAnalysisHistoryRecord {
  final String id;
  final String uid;
  final String mealType;
  final int itemCount;
  final int totalCalories;
  final double totalProteinG;
  final double totalCarbsG;
  final double totalFatG;
  final List<String> itemNames;
  final bool isUncertain;
  final String? source;
  final String dateKey;
  final DateTime createdAt;

  const FoodAnalysisHistoryRecord({
    required this.id,
    required this.uid,
    required this.mealType,
    required this.itemCount,
    required this.totalCalories,
    required this.totalProteinG,
    required this.totalCarbsG,
    required this.totalFatG,
    this.itemNames = const [],
    this.isUncertain = false,
    this.source,
    required this.dateKey,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'mealType': mealType,
    'itemCount': itemCount,
    'totalCalories': totalCalories,
    'totalProteinG': totalProteinG,
    'totalCarbsG': totalCarbsG,
    'totalFatG': totalFatG,
    'itemNames': itemNames.take(20).toList(),
    'isUncertain': isUncertain,
    'source': source,
    'dateKey': dateKey,
    'createdAt': toUtcTimestamp(createdAt),
  };

  factory FoodAnalysisHistoryRecord.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    final namesRaw = map['itemNames'];
    return FoodAnalysisHistoryRecord(
      id: id,
      uid: map['uid'] as String? ?? '',
      mealType: map['mealType'] as String? ?? 'Meal',
      itemCount: (map['itemCount'] as num?)?.toInt() ?? 0,
      totalCalories: (map['totalCalories'] as num?)?.toInt() ?? 0,
      totalProteinG: (map['totalProteinG'] as num?)?.toDouble() ?? 0,
      totalCarbsG: (map['totalCarbsG'] as num?)?.toDouble() ?? 0,
      totalFatG: (map['totalFatG'] as num?)?.toDouble() ?? 0,
      itemNames: namesRaw is List
          ? namesRaw.map((e) => e.toString()).toList()
          : const [],
      isUncertain: map['isUncertain'] as bool? ?? false,
      source: map['source'] as String?,
      dateKey: map['dateKey'] as String? ?? '',
      createdAt: parseFirestoreDate(map['createdAt']),
    );
  }
}
