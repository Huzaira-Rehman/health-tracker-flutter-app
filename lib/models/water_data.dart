import 'package:flutter/foundation.dart';

/// Reactive facade synced from Firestore via `HealthRepository`.
/// Starts at 0 when no hydration entries exist (no fake demo data).
class WaterData {
  static final ValueNotifier<int> waterMl = ValueNotifier<int>(0);
  static final ValueNotifier<int> glasses = ValueNotifier<int>(0);
  static final ValueNotifier<int> goalMlNotifier = ValueNotifier<int>(2500);
  static final ValueNotifier<int> streakDaysNotifier = ValueNotifier<int>(0);

  static int get dailyGoalMl => goalMlNotifier.value;
  static int get streakDays => streakDaysNotifier.value;

  static void syncFromRepository({
    required int todayMl,
    required int todayEntriesCount,
    required int goalMl,
    required int streak,
  }) {
    if (waterMl.value != todayMl) {
      waterMl.value = todayMl;
    }
    if (glasses.value != todayEntriesCount) {
      glasses.value = todayEntriesCount;
    }
    if (goalMlNotifier.value != goalMl && goalMl > 0) {
      goalMlNotifier.value = goalMl;
    }
    if (streakDaysNotifier.value != streak) {
      streakDaysNotifier.value = streak;
    }
  }

  static void addWater(int amount) {
    if (amount <= 0) return;
    waterMl.value += amount;
    glasses.value += 1;
  }

  static int get remainingMl {
    final remaining = dailyGoalMl - waterMl.value;
    return remaining > 0 ? remaining : 0;
  }

  static double get progress {
    if (dailyGoalMl <= 0) return 0.0;
    return (waterMl.value / dailyGoalMl).clamp(0.0, 1.0);
  }

  static String get formattedWater {
    return '${(waterMl.value / 1000).toStringAsFixed(1)} L';
  }
}
