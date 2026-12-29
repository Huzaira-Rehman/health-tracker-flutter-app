import 'package:cloud_firestore/cloud_firestore.dart';

DateTime parseFirestoreDate(dynamic value, [DateTime? fallback]) {
  if (value is Timestamp) return value.toDate().toLocal();
  if (value is DateTime) return value.toLocal();
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed.toLocal();
  }
  return (fallback ?? DateTime.now()).toLocal();
}

Timestamp toUtcTimestamp(DateTime date) => Timestamp.fromDate(date.toUtc());

class UserGoals {
  final int dailySteps;
  final int dailyWaterMl;
  final double dailySleepHours;
  final int weeklyWorkouts;
  final double targetWeightKg;
  final int dailyCalories;
  final double dailyProteinG;
  final double dailyCarbsG;
  final double dailyFatG;

  const UserGoals({
    this.dailySteps = 10000,
    this.dailyWaterMl = 2500,
    this.dailySleepHours = 8.0,
    this.weeklyWorkouts = 4,
    this.targetWeightKg = 0.0,
    this.dailyCalories = 2000,
    this.dailyProteinG = 100.0,
    this.dailyCarbsG = 250.0,
    this.dailyFatG = 65.0,
  });

  UserGoals copyWith({
    int? dailySteps,
    int? dailyWaterMl,
    double? dailySleepHours,
    int? weeklyWorkouts,
    double? targetWeightKg,
    int? dailyCalories,
    double? dailyProteinG,
    double? dailyCarbsG,
    double? dailyFatG,
  }) {
    return UserGoals(
      dailySteps: dailySteps ?? this.dailySteps,
      dailyWaterMl: dailyWaterMl ?? this.dailyWaterMl,
      dailySleepHours: dailySleepHours ?? this.dailySleepHours,
      weeklyWorkouts: weeklyWorkouts ?? this.weeklyWorkouts,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      dailyCalories: dailyCalories ?? this.dailyCalories,
      dailyProteinG: dailyProteinG ?? this.dailyProteinG,
      dailyCarbsG: dailyCarbsG ?? this.dailyCarbsG,
      dailyFatG: dailyFatG ?? this.dailyFatG,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dailySteps': dailySteps,
      'dailyWaterMl': dailyWaterMl,
      'dailySleepHours': dailySleepHours,
      'weeklyWorkouts': weeklyWorkouts,
      'targetWeightKg': targetWeightKg,
      'dailyCalories': dailyCalories,
      'dailyProteinG': dailyProteinG,
      'dailyCarbsG': dailyCarbsG,
      'dailyFatG': dailyFatG,
    };
  }

  factory UserGoals.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserGoals();
    return UserGoals(
      dailySteps: (map['dailySteps'] as num?)?.toInt() ?? 10000,
      dailyWaterMl: (map['dailyWaterMl'] as num?)?.toInt() ?? 2500,
      dailySleepHours: (map['dailySleepHours'] as num?)?.toDouble() ?? 8.0,
      weeklyWorkouts: (map['weeklyWorkouts'] as num?)?.toInt() ?? 4,
      targetWeightKg: (map['targetWeightKg'] as num?)?.toDouble() ?? 0.0,
      dailyCalories: (map['dailyCalories'] as num?)?.toInt() ?? 2000,
      dailyProteinG: (map['dailyProteinG'] as num?)?.toDouble() ?? 100.0,
      dailyCarbsG: (map['dailyCarbsG'] as num?)?.toDouble() ?? 250.0,
      dailyFatG: (map['dailyFatG'] as num?)?.toDouble() ?? 65.0,
    );
  }
}

class UserSettings {
  final bool pushNotifications;
  final bool medicineReminders;
  final bool waterReminders;
  final bool workoutReminders;
  final bool biometricLock;
  final bool healthTips;
  final String unitSystem;
  final String language;
  final String themeMode;

  const UserSettings({
    this.pushNotifications = true,
    this.medicineReminders = true,
    this.waterReminders = true,
    this.workoutReminders = false,
    this.biometricLock = false,
    this.healthTips = true,
    this.unitSystem = 'Metric',
    this.language = 'English',
    this.themeMode = 'Light',
  });

  UserSettings copyWith({
    bool? pushNotifications,
    bool? medicineReminders,
    bool? waterReminders,
    bool? workoutReminders,
    bool? biometricLock,
    bool? healthTips,
    String? unitSystem,
    String? language,
    String? themeMode,
  }) {
    return UserSettings(
      pushNotifications: pushNotifications ?? this.pushNotifications,
      medicineReminders: medicineReminders ?? this.medicineReminders,
      waterReminders: waterReminders ?? this.waterReminders,
      workoutReminders: workoutReminders ?? this.workoutReminders,
      biometricLock: biometricLock ?? this.biometricLock,
      healthTips: healthTips ?? this.healthTips,
      unitSystem: unitSystem ?? this.unitSystem,
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'pushNotifications': pushNotifications,
      'medicineReminders': medicineReminders,
      'waterReminders': waterReminders,
      'workoutReminders': workoutReminders,
      'biometricLock': biometricLock,
      'healthTips': healthTips,
      'unitSystem': unitSystem,
      'language': language,
      'themeMode': themeMode,
    };
  }

  factory UserSettings.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const UserSettings();
    return UserSettings(
      pushNotifications: map['pushNotifications'] as bool? ?? true,
      medicineReminders: map['medicineReminders'] as bool? ?? true,
      waterReminders: map['waterReminders'] as bool? ?? true,
      workoutReminders: map['workoutReminders'] as bool? ?? false,
      biometricLock: map['biometricLock'] as bool? ?? false,
      healthTips: map['healthTips'] as bool? ?? true,
      unitSystem: map['unitSystem'] as String? ?? 'Metric',
      language: map['language'] as String? ?? 'English',
      themeMode: map['themeMode'] as String? ?? 'Light',
    );
  }
}

class EmergencyCard {
  final String fullName;
  final String age;
  final String bloodGroup;
  final String allergies;
  final String emergencyContact;
  final String emergencyPhone;
  final String medicalNotes;
  final DateTime? updatedAt;

  const EmergencyCard({
    this.fullName = '',
    this.age = '',
    this.bloodGroup = '',
    this.allergies = '',
    this.emergencyContact = '',
    this.emergencyPhone = '',
    this.medicalNotes = '',
    this.updatedAt,
  });

  bool get isEmpty =>
      fullName.trim().isEmpty &&
      age.trim().isEmpty &&
      bloodGroup.trim().isEmpty &&
      allergies.trim().isEmpty &&
      emergencyContact.trim().isEmpty &&
      emergencyPhone.trim().isEmpty &&
      medicalNotes.trim().isEmpty;

  EmergencyCard copyWith({
    String? fullName,
    String? age,
    String? bloodGroup,
    String? allergies,
    String? emergencyContact,
    String? emergencyPhone,
    String? medicalNotes,
    DateTime? updatedAt,
  }) {
    return EmergencyCard(
      fullName: fullName ?? this.fullName,
      age: age ?? this.age,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      allergies: allergies ?? this.allergies,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      emergencyPhone: emergencyPhone ?? this.emergencyPhone,
      medicalNotes: medicalNotes ?? this.medicalNotes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName.trim(),
      'age': age.trim(),
      'bloodGroup': bloodGroup.trim(),
      'allergies': allergies.trim(),
      'emergencyContact': emergencyContact.trim(),
      'emergencyPhone': emergencyPhone.trim(),
      'medicalNotes': medicalNotes.trim(),
      'updatedAt': toUtcTimestamp(DateTime.now()),
    };
  }

  factory EmergencyCard.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const EmergencyCard();
    return EmergencyCard(
      fullName: map['fullName'] as String? ?? '',
      age: map['age']?.toString() ?? '',
      bloodGroup: map['bloodGroup'] as String? ?? '',
      allergies: map['allergies'] as String? ?? '',
      emergencyContact: map['emergencyContact'] as String? ?? '',
      emergencyPhone: map['emergencyPhone'] as String? ?? '',
      medicalNotes: map['medicalNotes'] as String? ?? '',
      updatedAt: map['updatedAt'] != null
          ? parseFirestoreDate(map['updatedAt'])
          : null,
    );
  }
}

class UserProfile {
  final String uid;
  final String fullName;
  final String email;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final double? startingWeightKg;
  final String activityLevel;
  final List<String> selectedGoals;
  final bool onboardingCompleted;
  final String? profileImageUrl;
  final UserGoals goals;
  final UserSettings settings;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProfile({
    required this.uid,
    required this.fullName,
    required this.email,
    this.age,
    this.heightCm,
    this.weightKg,
    this.startingWeightKg,
    this.activityLevel = 'Moderately active',
    this.selectedGoals = const [],
    this.onboardingCompleted = false,
    this.profileImageUrl,
    this.goals = const UserGoals(),
    this.settings = const UserSettings(),
    required this.createdAt,
    required this.updatedAt,
  });

  UserProfile copyWith({
    String? fullName,
    String? email,
    int? age,
    double? heightCm,
    double? weightKg,
    double? startingWeightKg,
    String? activityLevel,
    List<String>? selectedGoals,
    bool? onboardingCompleted,
    String? profileImageUrl,
    UserGoals? goals,
    UserSettings? settings,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      startingWeightKg: startingWeightKg ?? this.startingWeightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      selectedGoals: selectedGoals ?? this.selectedGoals,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      goals: goals ?? this.goals,
      settings: settings ?? this.settings,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName.trim(),
      'email': email.trim(),
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'startingWeightKg': startingWeightKg,
      'activityLevel': activityLevel,
      'selectedGoals': selectedGoals,
      'onboardingCompleted': onboardingCompleted,
      'profileImageUrl': profileImageUrl,
      'goals': goals.toMap(),
      'settings': settings.toMap(),
      'createdAt': toUtcTimestamp(createdAt),
      'updatedAt': toUtcTimestamp(updatedAt),
    };
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    final goalsRaw = map['selectedGoals'];
    final parsedGoals = goalsRaw is List
        ? goalsRaw.map((e) => e.toString()).toList()
        : <String>[];

    return UserProfile(
      uid: uid,
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      age: (map['age'] as num?)?.toInt(),
      heightCm: (map['heightCm'] as num?)?.toDouble(),
      weightKg: (map['weightKg'] as num?)?.toDouble(),
      startingWeightKg: (map['startingWeightKg'] as num?)?.toDouble(),
      activityLevel: map['activityLevel'] as String? ?? 'Moderately active',
      selectedGoals: parsedGoals,
      onboardingCompleted: map['onboardingCompleted'] as bool? ?? false,
      profileImageUrl: map['profileImageUrl'] as String?,
      goals: UserGoals.fromMap(
        map['goals'] is Map
            ? Map<String, dynamic>.from(map['goals'] as Map)
            : null,
      ),
      settings: UserSettings.fromMap(
        map['settings'] is Map
            ? Map<String, dynamic>.from(map['settings'] as Map)
            : null,
      ),
      createdAt: parseFirestoreDate(map['createdAt']),
      updatedAt: parseFirestoreDate(map['updatedAt']),
    );
  }
}
