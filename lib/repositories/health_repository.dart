import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/glucose_data.dart';
import '../models/health_records.dart';
import '../models/medicine_data.dart';
import '../models/step_data.dart';
import '../models/user_profile_model.dart';
import '../models/water_data.dart';
import '../services/fitness_service.dart';
import '../services/hydration_sleep_service.dart';
import '../services/local_notification_service.dart';
import '../services/medicine_service.dart';
import '../services/nutrition_service.dart';
import '../services/user_service.dart';
import '../services/vitals_service.dart';
import '../services/wellbeing_service.dart';
import '../utils/date_utils.dart';
import '../utils/health_calculations.dart';
import 'app_preferences_controller.dart';

/// Central reactive repository bound to the currently authenticated Firebase
/// user's Firestore collections.
///
/// Clears all cached data immediately on logout or user switch so records from
/// different accounts are never mixed.
class HealthRepository extends ChangeNotifier {
  HealthRepository._();

  static final HealthRepository instance = HealthRepository._();

  late final UserService _userService = UserService();
  late final FitnessService _fitnessService = FitnessService();
  late final NutritionService _nutritionService = NutritionService();
  late final HydrationSleepService _hydrationSleepService =
      HydrationSleepService();
  late final VitalsService _vitalsService = VitalsService();
  late final MedicineService _medicineService = MedicineService();
  late final WellbeingService _wellbeingService = WellbeingService();

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  String? _uid;
  String? _lastError;
  bool _isLoading = false;
  bool _notificationsLoading = false;
  String? _notificationsError;
  StreamSubscription<List<AppNotificationItem>>? _notificationsSubscription;
  Future<void> Function(String id)? _testMarkNotificationRead;
  Future<void> Function()? _testMarkAllNotificationsRead;
  Future<void> Function(String id)? _testDeleteNotification;
  Future<void> Function()? _testClearAllNotifications;
  Future<void> Function()? _testSyncNotifications;

  UserProfile? _profile;
  EmergencyCard _emergencyCard = const EmergencyCard();
  List<StepRecord> _stepRecords = const [];
  List<WorkoutRecord> _workouts = const [];
  List<FoodEntry> _foodEntries = const [];
  List<FoodAnalysisHistoryRecord> _foodAnalysisHistory = const [];
  List<WaterEntry> _waterEntries = const [];
  List<SleepRecord> _sleepRecords = const [];
  List<VitalRecord> _vitals = const [];
  List<MedicineRecord> _medicines = const [];
  List<MoodRecord> _moodRecords = const [];
  List<SymptomRecord> _symptomRecords = const [];
  List<AppNotificationItem> _notifications = const [];

  String? get uid {
    if (_uid != null) return _uid;
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }
  String? get lastError => _lastError;
  bool get isLoading => _isLoading;
  bool get notificationsLoading => _notificationsLoading;
  String? get notificationsError => _notificationsError;

  UserProfile? get profile => _profile;
  UserGoals get goals => _profile?.goals ?? const UserGoals();
  UserSettings get settings => _profile?.settings ?? const UserSettings();
  EmergencyCard get emergencyCard => _emergencyCard;

  List<StepRecord> get stepRecords => _stepRecords;
  List<WorkoutRecord> get workouts => _workouts;
  List<FoodEntry> get foodEntries => _foodEntries;
  List<FoodAnalysisHistoryRecord> get foodAnalysisHistory =>
      _foodAnalysisHistory;
  List<WaterEntry> get waterEntries => _waterEntries;
  List<SleepRecord> get sleepRecords => _sleepRecords;
  List<VitalRecord> get vitals => _vitals;
  List<MedicineRecord> get medicines => _medicines;
  List<MoodRecord> get moodRecords => _moodRecords;
  List<SymptomRecord> get symptomRecords => _symptomRecords;
  List<AppNotificationItem> get notifications => _notifications;

  /// Binds all Firestore listeners for [userId]. Safe to call repeatedly.
  void bindUser(String userId) {
    if (_uid == userId && _subscriptions.isNotEmpty) return;

    _cancelSubscriptions();
    _uid = userId;
    _isLoading = true;
    _lastError = null;
    _notificationsLoading = true;
    _notificationsError = null;
    notifyListeners();

    LocalNotificationService.instance.configurePersistence(
      activeUidProvider: () => _uid,
      onPersist: ({
        required String id,
        required String title,
        required String message,
        required String type,
        required DateTime createdAt,
      }) async {
        final targetUid = _uid;
        if (targetUid == null || targetUid.isEmpty) return;
        await _wellbeingService.persistNotification(
          uid: targetUid,
          id: id,
          title: title,
          message: message,
          type: type,
          createdAt: createdAt,
        );
      },
    );

    void handleError(Object error) {
      _lastError = error.toString();
      _isLoading = false;
      notifyListeners();
    }

    _subscriptions.add(
      _userService.watchProfile(userId).listen((value) {
        _profile = value;
        _isLoading = false;
        if (value != null) {
          AppPreferencesController.instance
              .applyFromUserSettings(value.settings);
          unawaited(
            LocalNotificationService.instance
                .recordEnabledReminders(userId, value.settings)
                .then((_) => syncDeviceNotifications())
                .catchError((_) {}),
          );
        }
        _syncLegacyFacades();
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _userService.watchEmergencyCard(userId).listen((value) {
        _emergencyCard = value;
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _fitnessService.watchSteps(userId).listen((list) {
        _stepRecords = list;
        _syncLegacyFacades();
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _fitnessService.watchWorkouts(userId).listen((list) {
        _workouts = list;
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _nutritionService.watchFoodEntries(userId).listen((list) {
        _foodEntries = list;
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _nutritionService.watchFoodAnalysisHistory(userId).listen((list) {
        _foodAnalysisHistory = list;
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _hydrationSleepService.watchWaterEntries(userId).listen((list) {
        _waterEntries = list;
        _syncLegacyFacades();
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _hydrationSleepService.watchSleepRecords(userId).listen((list) {
        _sleepRecords = list;
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _vitalsService.watchAllVitals(userId).listen((list) {
        _vitals = list;
        _syncLegacyFacades();
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _medicineService.watchMedicines(userId).listen((list) {
        _medicines = list;
        _syncLegacyFacades();
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _wellbeingService.watchMoodRecords(userId).listen((list) {
        _moodRecords = list;
        notifyListeners();
      }, onError: handleError),
    );

    _subscriptions.add(
      _wellbeingService.watchSymptomRecords(userId).listen((list) {
        _symptomRecords = list;
        notifyListeners();
      }, onError: handleError),
    );

    _subscribeNotifications(userId);
  }

  void _subscribeNotifications(String userId) {
    _notificationsSubscription?.cancel();
    _notificationsLoading = true;
    _notificationsError = null;
    _notificationsSubscription = _wellbeingService
        .watchNotifications(userId)
        .listen(
          (list) {
            _notifications = list;
            _notificationsLoading = false;
            _notificationsError = null;
            notifyListeners();
          },
          onError: (Object error) {
            _notificationsLoading = false;
            _notificationsError = error.toString();
            notifyListeners();
          },
        );
  }

  /// Re-subscribes to the authenticated user's notifications stream after an error.
  void retryNotifications() {
    final activeUid = uid;
    if (activeUid == null || activeUid.isEmpty) {
      _notificationsLoading = false;
      _notificationsError = 'Please log in to view your notifications.';
      notifyListeners();
      return;
    }
    _subscribeNotifications(activeUid);
    notifyListeners();
    unawaited(syncDeviceNotifications());
  }

  /// Ensures listeners are active for the current Firebase user.
  void ensureBound() {
    String? current;
    try {
      current = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return;
    }
    if (current != null && current != _uid) {
      bindUser(current);
    }
  }

  void _cancelSubscriptions() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    _notificationsSubscription?.cancel();
    _notificationsSubscription = null;
  }

  void clear() {
    _cancelSubscriptions();
    _uid = null;
    _lastError = null;
    _isLoading = false;
    _notificationsLoading = false;
    _notificationsError = null;
    _testMarkNotificationRead = null;
    _testMarkAllNotificationsRead = null;
    _testDeleteNotification = null;
    _testClearAllNotifications = null;
    _testSyncNotifications = null;
    _profile = null;
    _emergencyCard = const EmergencyCard();
    _stepRecords = const [];
    _workouts = const [];
    _foodEntries = const [];
    _foodAnalysisHistory = const [];
    _waterEntries = const [];
    _sleepRecords = const [];
    _vitals = const [];
    _medicines = const [];
    _moodRecords = const [];
    _symptomRecords = const [];
    _notifications = const [];
    _syncLegacyFacades();
    notifyListeners();
  }

  void _syncLegacyFacades() {
    StepData.syncFromRepository(
      todaySteps: stepsForDate(HealthDateUtils.todayKey),
      dailyGoal: goals.dailySteps,
    );
    WaterData.syncFromRepository(
      todayMl: waterMlForDate(HealthDateUtils.todayKey),
      todayEntriesCount: waterEntriesForDate(HealthDateUtils.todayKey).length,
      goalMl: goals.dailyWaterMl,
      streak: currentStreakDays,
    );
    GlucoseData.syncFromRepository(glucoseReadings);
    MedicineData.syncFromRepository(
      _medicines,
      todayKey: HealthDateUtils.todayKey,
    );
  }

  String _requireUid() {
    final activeUid = uid;
    if (activeUid == null || activeUid.isEmpty) {
      throw StateError('Please log in to save or access your health data.');
    }
    return activeUid;
  }

  // --- Computed helpers (100% real data) ---
  int stepsForDate(String dateKey) => _stepRecords
      .where((r) => r.dateKey == dateKey)
      .fold(0, (sum, r) => sum + r.steps);

  int get todaySteps => stepsForDate(HealthDateUtils.todayKey);

  List<WaterEntry> waterEntriesForDate(String dateKey) =>
      _waterEntries.where((r) => r.dateKey == dateKey).toList();

  int waterMlForDate(String dateKey) => _waterEntries
      .where((r) => r.dateKey == dateKey)
      .fold(0, (sum, r) => sum + r.amountMl);

  int get todayWaterMl => waterMlForDate(HealthDateUtils.todayKey);

  List<FoodEntry> foodEntriesForDate(String dateKey) =>
      _foodEntries.where((r) => r.dateKey == dateKey).toList();

  int caloriesConsumedForDate(String dateKey) => _foodEntries
      .where((r) => r.dateKey == dateKey)
      .fold(0, (sum, r) => sum + r.calories);

  int get todayCaloriesConsumed =>
      caloriesConsumedForDate(HealthDateUtils.todayKey);

  int caloriesBurnedForDate(String dateKey) => _workouts
      .where((w) => w.dateKey == dateKey)
      .fold(0, (sum, w) => sum + (w.caloriesBurned ?? 0));

  int get todayCaloriesBurned =>
      caloriesBurnedForDate(HealthDateUtils.todayKey);

  double proteinForDate(String dateKey) => _foodEntries
      .where((r) => r.dateKey == dateKey)
      .fold(0.0, (sum, r) => sum + r.proteinG);

  double carbsForDate(String dateKey) => _foodEntries
      .where((r) => r.dateKey == dateKey)
      .fold(0.0, (sum, r) => sum + r.carbsG);

  double fatForDate(String dateKey) => _foodEntries
      .where((r) => r.dateKey == dateKey)
      .fold(0.0, (sum, r) => sum + r.fatG);

  SleepRecord? sleepForDate(String dateKey) {
    for (final s in _sleepRecords) {
      if (s.dateKey == dateKey) return s;
    }
    return null;
  }

  SleepRecord? get latestSleep =>
      _sleepRecords.isNotEmpty ? _sleepRecords.first : null;

  double get todaySleepHours =>
      sleepForDate(HealthDateUtils.todayKey)?.durationHours ?? 0.0;

  List<VitalRecord> vitalsOfType(String type) =>
      _vitals.where((v) => v.type == type).toList();

  VitalRecord? latestVital(String type) {
    for (final v in _vitals) {
      if (v.type == type) return v;
    }
    return null;
  }

  List<VitalRecord> get heartRateReadings => vitalsOfType(VitalType.heartRate);
  List<VitalRecord> get bloodPressureReadings =>
      vitalsOfType(VitalType.bloodPressure);
  List<VitalRecord> get glucoseReadings => vitalsOfType(VitalType.bloodGlucose);
  List<VitalRecord> get oxygenReadings => vitalsOfType(VitalType.bloodOxygen);
  List<VitalRecord> get temperatureReadings =>
      vitalsOfType(VitalType.bodyTemperature);
  List<VitalRecord> get weightReadings => vitalsOfType(VitalType.weight);

  double? get latestWeightKg =>
      latestVital(VitalType.weight)?.value ?? _profile?.weightKg;

  double? get heightCm => _profile?.heightCm;

  double? get latestBmi => HealthCalculations.calculateBmi(
    heightCm: heightCm,
    weightKg: latestWeightKg,
  );

  int workoutsThisWeek() {
    final start = HealthDateUtils.startOfWeek(DateTime.now());
    return _workouts
        .where((w) => !w.startedAt.toLocal().isBefore(start))
        .length;
  }

  int get todayWellnessScore => HealthCalculations.calculateDailyWellnessScore(
    steps: todaySteps,
    stepGoal: goals.dailySteps,
    waterMl: todayWaterMl,
    waterGoalMl: goals.dailyWaterMl,
    sleepHours: todaySleepHours > 0
        ? todaySleepHours
        : (latestSleep?.durationHours ?? 0),
    sleepGoalHours: goals.dailySleepHours,
    caloriesConsumed: todayCaloriesConsumed,
    calorieGoal: goals.dailyCalories,
  );

  Set<String> get activeDateKeys {
    final keys = <String>{};
    for (final r in _stepRecords) {
      if (r.steps > 0) keys.add(r.dateKey);
    }
    for (final r in _waterEntries) {
      if (r.amountMl > 0) keys.add(r.dateKey);
    }
    for (final r in _foodEntries) {
      keys.add(r.dateKey);
    }
    for (final r in _sleepRecords) {
      keys.add(r.dateKey);
    }
    for (final r in _workouts) {
      keys.add(r.dateKey);
    }
    return keys;
  }

  int get currentStreakDays =>
      HealthCalculations.calculateStreak(activeDateKeys);

  int get unreadNotificationCount =>
      _notifications.where((n) => n.unread).length;

  /// Returns daily wellness score (0..100) for each of the last [days] days.
  List<double> wellnessTrend(int days) {
    return HealthDateUtils.recentDays(days).map((date) {
      final key = HealthDateUtils.dateKey(date);
      return HealthCalculations.calculateDailyWellnessScore(
        steps: stepsForDate(key),
        stepGoal: goals.dailySteps,
        waterMl: waterMlForDate(key),
        waterGoalMl: goals.dailyWaterMl,
        sleepHours: sleepForDate(key)?.durationHours ?? 0,
        sleepGoalHours: goals.dailySleepHours,
        caloriesConsumed: caloriesConsumedForDate(key),
        calorieGoal: goals.dailyCalories,
      ).toDouble();
    }).toList();
  }

  List<int> dailyStepTotals(int days, {DateTime? end}) {
    return HealthDateUtils.recentDays(days, end: end)
        .map((date) => stepsForDate(HealthDateUtils.dateKey(date)))
        .toList();
  }

  List<int> dailyWaterTotals(int days, {DateTime? end}) {
    return HealthDateUtils.recentDays(days, end: end)
        .map((date) => waterMlForDate(HealthDateUtils.dateKey(date)))
        .toList();
  }

  List<double> dailySleepTotals(int days, {DateTime? end}) {
    return HealthDateUtils.recentDays(days, end: end)
        .map((date) => sleepForDate(HealthDateUtils.dateKey(date))?.durationHours ?? 0.0)
        .toList();
  }

  List<int> dailyCalorieTotals(int days, {DateTime? end}) {
    return HealthDateUtils.recentDays(days, end: end)
        .map((date) => caloriesConsumedForDate(HealthDateUtils.dateKey(date)))
        .toList();
  }

  // --- CRUD Operations ---
  Future<void> saveOnboardingSetup({
    required int age,
    required double heightCm,
    required double weightKg,
    required String activityLevel,
    required List<String> selectedGoals,
  }) async {
    final activeUid = _requireUid();
    await _userService.saveOnboardingSetup(
      uid: activeUid,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: activityLevel,
      selectedGoals: selectedGoals,
    );
    await _vitalsService.addVital(
      uid: activeUid,
      type: VitalType.weight,
      value: weightKg,
      unit: 'kg',
      notes: 'Initial setup weight',
    );
  }

  Future<void> updateProfile({
    String? fullName,
    int? age,
    double? heightCm,
    double? weightKg,
  }) {
    return _userService.updateProfileFields(
      uid: _requireUid(),
      fullName: fullName,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
    );
  }

  Future<void> updateGoals(UserGoals updated) =>
      _userService.updateGoals(_requireUid(), updated);

  Future<void> updateSettings(UserSettings updated) async {
    await AppPreferencesController.instance.applyFromUserSettings(updated);
    await _userService.updateSettings(_requireUid(), updated);
  }

  Future<void> saveEmergencyCard(EmergencyCard card) =>
      _userService.saveEmergencyCard(_requireUid(), card);

  Future<StepRecord> addSteps(int steps, {String? notes}) =>
      _fitnessService.addSteps(uid: _requireUid(), steps: steps, notes: notes);

  Future<void> deleteStepRecord(String id) =>
      _fitnessService.deleteStepRecord(_requireUid(), id);

  Future<WorkoutRecord> saveWorkout({
    required String title,
    required String category,
    required int durationMinutes,
    int? caloriesBurned,
    List<String> exercisesCompleted = const [],
    String? notes,
  }) => _fitnessService.saveWorkout(
    uid: _requireUid(),
    title: title,
    category: category,
    durationMinutes: durationMinutes,
    caloriesBurned: caloriesBurned,
    exercisesCompleted: exercisesCompleted,
    notes: notes,
  );

  Future<void> deleteWorkout(String id) =>
      _fitnessService.deleteWorkout(_requireUid(), id);

  Future<FoodEntry> addFoodEntry({
    required String name,
    required String servingSize,
    required String mealType,
    required int calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    double fiberG = 0,
    double sugarG = 0,
  }) => _nutritionService.addFoodEntry(
    uid: _requireUid(),
    name: name,
    servingSize: servingSize,
    mealType: mealType,
    calories: calories,
    proteinG: proteinG,
    carbsG: carbsG,
    fatG: fatG,
    fiberG: fiberG,
    sugarG: sugarG,
  );

  Future<void> updateFoodEntry(FoodEntry entry) {
    final activeUid = _requireUid();
    final scoped = FoodEntry(
      id: entry.id,
      uid: activeUid,
      name: entry.name.trim(),
      servingSize: entry.servingSize.trim(),
      mealType: entry.mealType,
      calories: entry.calories < 0 ? 0 : entry.calories,
      proteinG: entry.proteinG < 0 ? 0 : entry.proteinG,
      carbsG: entry.carbsG < 0 ? 0 : entry.carbsG,
      fatG: entry.fatG < 0 ? 0 : entry.fatG,
      fiberG: entry.fiberG < 0 ? 0 : entry.fiberG,
      sugarG: entry.sugarG < 0 ? 0 : entry.sugarG,
      dateKey: entry.dateKey,
      recordedAt: entry.recordedAt,
      updatedAt: DateTime.now(),
    );
    return _nutritionService.updateFoodEntry(scoped);
  }

  Future<FoodAnalysisHistoryRecord> saveFoodAnalysisHistory({
    required String mealType,
    required int itemCount,
    required int totalCalories,
    required double totalProteinG,
    required double totalCarbsG,
    required double totalFatG,
    required List<String> itemNames,
    required bool isUncertain,
    String? source,
  }) => _nutritionService.saveFoodAnalysisHistory(
    uid: _requireUid(),
    mealType: mealType,
    itemCount: itemCount,
    totalCalories: totalCalories,
    totalProteinG: totalProteinG,
    totalCarbsG: totalCarbsG,
    totalFatG: totalFatG,
    itemNames: itemNames,
    isUncertain: isUncertain,
    source: source,
  );

  Future<void> deleteFoodAnalysisHistory(String id) =>
      _nutritionService.deleteFoodAnalysisHistory(_requireUid(), id);

  Future<void> deleteFoodEntry(String id) =>
      _nutritionService.deleteFoodEntry(_requireUid(), id);

  Future<WaterEntry> addWater(int amountMl) =>
      _hydrationSleepService.addWater(uid: _requireUid(), amountMl: amountMl);

  Future<void> deleteWaterEntry(String id) =>
      _hydrationSleepService.deleteWaterEntry(_requireUid(), id);

  Future<void> deleteSleepRecord(String id) =>
      _hydrationSleepService.deleteSleepRecord(_requireUid(), id);

  Future<SleepRecord> saveSleep({
    required int bedtimeHour,
    required int bedtimeMinute,
    required int wakeHour,
    required int wakeMinute,
    String? notes,
    DateTime? recordedAt,
  }) => _hydrationSleepService.saveSleep(
    uid: _requireUid(),
    bedtimeHour: bedtimeHour,
    bedtimeMinute: bedtimeMinute,
    wakeHour: wakeHour,
    wakeMinute: wakeMinute,
    notes: notes,
    recordedAt: recordedAt,
  );

  Future<VitalRecord> addHeartRate(int bpm) => _vitalsService.addVital(
    uid: _requireUid(),
    type: VitalType.heartRate,
    value: bpm.toDouble(),
    unit: 'bpm',
  );

  Future<VitalRecord> addBloodPressure({
    required int systolic,
    required int diastolic,
  }) => _vitalsService.addVital(
    uid: _requireUid(),
    type: VitalType.bloodPressure,
    value: systolic.toDouble(),
    secondaryValue: diastolic.toDouble(),
    unit: 'mmHg',
  );

  Future<VitalRecord> addGlucose({
    required int value,
    required String type,
  }) => _vitalsService.addVital(
    uid: _requireUid(),
    type: VitalType.bloodGlucose,
    value: value.toDouble(),
    unit: 'mg/dL',
    context: type,
  );

  Future<VitalRecord> addOxygen(int percentage) => _vitalsService.addVital(
    uid: _requireUid(),
    type: VitalType.bloodOxygen,
    value: percentage.toDouble(),
    unit: '%',
  );

  Future<VitalRecord> addTemperatureCelsius(double celsius) =>
      _vitalsService.addVital(
        uid: _requireUid(),
        type: VitalType.bodyTemperature,
        value: celsius,
        unit: '°C',
      );

  Future<VitalRecord> addWeight(double kg) async {
    final activeUid = _requireUid();
    final record = await _vitalsService.addVital(
      uid: activeUid,
      type: VitalType.weight,
      value: kg,
      unit: 'kg',
    );
    await _userService.updateProfileFields(uid: activeUid, weightKg: kg);
    return record;
  }

  Future<void> updateHeightAndWeight({
    required double heightCm,
    required double weightKg,
  }) async {
    final activeUid = _requireUid();
    await _userService.updateProfileFields(
      uid: activeUid,
      heightCm: heightCm,
      weightKg: weightKg,
    );
    await _vitalsService.addVital(
      uid: activeUid,
      type: VitalType.weight,
      value: weightKg,
      unit: 'kg',
    );
  }

  Future<void> deleteVital(String id) =>
      _vitalsService.deleteVital(_requireUid(), id);

  Future<MedicineRecord> addMedicine({
    required String name,
    required String dosage,
    required String type,
    required String time,
    required String instruction,
  }) => _medicineService.addMedicine(
    uid: _requireUid(),
    name: name,
    dosage: dosage,
    type: type,
    time: time,
    instruction: instruction,
  );

  Future<void> updateMedicine({
    required String id,
    required String name,
    required String dosage,
    required String type,
    required String time,
    required String instruction,
  }) => _medicineService.updateMedicine(
    uid: _requireUid(),
    id: id,
    name: name,
    dosage: dosage,
    type: type,
    time: time,
    instruction: instruction,
  );

  Future<void> toggleMedicineTaken(MedicineRecord medicine) =>
      _medicineService.toggleTakenForDate(
        uid: _requireUid(),
        medicine: medicine,
      );

  Future<void> deleteMedicine(String id) =>
      _medicineService.deleteMedicine(_requireUid(), id);

  Future<MoodRecord> saveMood({
    required int moodValue,
    required String label,
    required List<String> factors,
    required String notes,
  }) => _wellbeingService.saveMood(
    uid: _requireUid(),
    moodValue: moodValue,
    label: label,
    factors: factors,
    notes: notes,
  );

  Future<void> deleteMood(String id) =>
      _wellbeingService.deleteMood(_requireUid(), id);

  Future<SymptomRecord> addSymptom({
    required String symptom,
    required int severity,
    required String duration,
    required String notes,
    DateTime? recordedAt,
  }) => _wellbeingService.addSymptom(
    uid: _requireUid(),
    symptom: symptom,
    severity: severity,
    duration: duration,
    notes: notes,
    recordedAt: recordedAt,
  );

  Future<void> deleteSymptom(String id) =>
      _wellbeingService.deleteSymptom(_requireUid(), id);

  Future<bool> persistNotification({
    String? id,
    required String title,
    required String message,
    required String type,
    DateTime? createdAt,
  }) => _wellbeingService.persistNotification(
    uid: _requireUid(),
    id: id,
    title: title,
    message: message,
    type: type,
    createdAt: createdAt,
  );

  /// Captures any active or due scheduled device notifications and persists
  /// them under the current user's Firestore `notifications` subcollection.
  Future<void> syncDeviceNotifications() async {
    final testSync = _testSyncNotifications;
    if (testSync != null) {
      await testSync();
      return;
    }
    final activeUid = uid;
    if (activeUid == null || activeUid.isEmpty) return;
    try {
      await LocalNotificationService.instance.syncDeliveredAndDueNotifications(
        uid: activeUid,
        onPersist: ({
          required String id,
          required String title,
          required String message,
          required String type,
          required DateTime createdAt,
        }) async {
          await _wellbeingService.persistNotification(
            uid: activeUid,
            id: id,
            title: title,
            message: message,
            type: type,
            createdAt: createdAt,
          );
        },
      );
    } catch (_) {
      // Non-fatal: Firestore listener keeps showing persisted notifications.
    }
  }

  Future<void> markNotificationRead(String id) async {
    final previous = _notifications;
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx >= 0 && _notifications[idx].unread) {
      final updated = List<AppNotificationItem>.from(_notifications);
      updated[idx] = updated[idx].copyWith(unread: false);
      _notifications = updated;
      notifyListeners();
    }
    try {
      final testFn = _testMarkNotificationRead;
      if (testFn != null) {
        await testFn(id);
      } else {
        await _wellbeingService.markNotificationRead(_requireUid(), id);
      }
    } catch (_) {
      _notifications = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> markAllNotificationsRead() async {
    final previous = _notifications;
    final hadUnread = _notifications.any((n) => n.unread);
    if (!hadUnread) return;
    _notifications = _notifications
        .map((n) => n.unread ? n.copyWith(unread: false) : n)
        .toList();
    notifyListeners();
    try {
      final testFn = _testMarkAllNotificationsRead;
      if (testFn != null) {
        await testFn();
      } else {
        await _wellbeingService.markAllNotificationsRead(_requireUid(), previous);
      }
    } catch (_) {
      _notifications = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteNotification(String id) async {
    final previous = _notifications;
    _notifications = _notifications.where((n) => n.id != id).toList();
    notifyListeners();
    try {
      final testFn = _testDeleteNotification;
      if (testFn != null) {
        await testFn(id);
      } else {
        await _wellbeingService.deleteNotification(_requireUid(), id);
      }
    } catch (_) {
      _notifications = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> clearAllNotifications() async {
    final previous = _notifications;
    if (previous.isEmpty) return;
    _notifications = const [];
    notifyListeners();
    try {
      final testFn = _testClearAllNotifications;
      if (testFn != null) {
        await testFn();
      } else {
        await _wellbeingService.clearAllNotifications(_requireUid(), previous);
      }
    } catch (_) {
      _notifications = previous;
      notifyListeners();
      rethrow;
    }
  }

  @visibleForTesting
  void configureNotificationsForTesting({
    required String uid,
    required List<AppNotificationItem> notifications,
    bool loading = false,
    String? error,
    Future<void> Function(String id)? onMarkRead,
    Future<void> Function()? onMarkAllRead,
    Future<void> Function(String id)? onDelete,
    Future<void> Function()? onClearAll,
    Future<void> Function()? onSync,
  }) {
    _cancelSubscriptions();
    _uid = uid;
    _notifications = List<AppNotificationItem>.from(notifications)
      ..sort((a, b) {
        final cmp = b.createdAt.compareTo(a.createdAt);
        if (cmp != 0) return cmp;
        return b.id.compareTo(a.id);
      });
    _notificationsLoading = loading;
    _notificationsError = error;
    _testMarkNotificationRead = onMarkRead;
    _testMarkAllNotificationsRead = onMarkAllRead;
    _testDeleteNotification = onDelete;
    _testClearAllNotifications = onClearAll;
    _testSyncNotifications = onSync;
    notifyListeners();
  }
}
