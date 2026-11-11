import 'package:flutter/foundation.dart';

class WaterData {
  static final ValueNotifier<int> waterMl =
  ValueNotifier<int>(1800);

  static final ValueNotifier<int> glasses =
  ValueNotifier<int>(7);

  static const int dailyGoalMl = 2500;
  static const int streakDays = 6;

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
    return (waterMl.value / dailyGoalMl).clamp(0.0, 1.0);
  }

  static String get formattedWater {
    return '${(waterMl.value / 1000).toStringAsFixed(1)} L';
  }
}
