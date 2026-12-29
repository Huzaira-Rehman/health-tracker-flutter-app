import 'package:flutter/foundation.dart';

/// Reactive facade synced from Firestore via `HealthRepository`.
/// Starts at 0 when no step records exist (no fake demo data).
class StepData {
  static final ValueNotifier<int> steps = ValueNotifier<int>(0);
  static final ValueNotifier<int> goalNotifier = ValueNotifier<int>(10000);

  static int get goal => goalNotifier.value;

  static void syncFromRepository({
    required int todaySteps,
    required int dailyGoal,
  }) {
    if (steps.value != todaySteps) {
      steps.value = todaySteps;
    }
    if (goalNotifier.value != dailyGoal && dailyGoal > 0) {
      goalNotifier.value = dailyGoal;
    }
  }

  static void addSteps(int amount) {
    if (amount <= 0) return;
    steps.value += amount;
  }

  static double get progress {
    if (goal <= 0) return 0.0;
    return (steps.value / goal).clamp(0.0, 1.0);
  }

  static String formatSteps(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }
}
