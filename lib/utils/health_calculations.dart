import 'date_utils.dart';

/// Pure calculation helpers derived exclusively from real user records.
class HealthCalculations {
  HealthCalculations._();

  static double? calculateBmi({
    required double? heightCm,
    required double? weightKg,
  }) {
    if (heightCm == null || weightKg == null) return null;
    if (heightCm <= 0 || weightKg <= 0) return null;
    final meters = heightCm / 100.0;
    final bmi = weightKg / (meters * meters);
    return bmi.isFinite ? bmi : null;
  }

  static String bmiCategoryLabel(double bmi) {
    if (bmi < 18.5) return 'Below standard range';
    if (bmi < 25) return 'Within standard range';
    if (bmi < 30) return 'Above standard range';
    return 'Well above standard range';
  }

  static double celsiusToFahrenheit(double c) => (c * 9 / 5) + 32;
  static double fahrenheitToCelsius(double f) => (f - 32) * 5 / 9;

  /// Estimate distance in km from step count (average stride ~0.74 m).
  static double stepsToKm(int steps) => steps <= 0 ? 0 : (steps * 0.00074);

  /// Rough activity estimate from step count (~0.04 kcal per step).
  static int stepsToEstimatedCalories(int steps) =>
      steps <= 0 ? 0 : (steps * 0.04).round();

  /// Rough walking duration estimate (~105 steps per minute).
  static int stepsToEstimatedMinutes(int steps) =>
      steps <= 0 ? 0 : (steps / 105).round();

  /// Computes consecutive days streak ending today or yesterday
  /// based on a set of `YYYY-MM-DD` keys that contain real records.
  static int calculateStreak(Set<String> activeDateKeys, {DateTime? now}) {
    if (activeDateKeys.isEmpty) return 0;

    final today = HealthDateUtils.startOfLocalDay(now ?? DateTime.now());
    final todayKey = HealthDateUtils.dateKey(today);
    final yesterdayKey =
        HealthDateUtils.dateKey(today.subtract(const Duration(days: 1)));

    DateTime cursor;
    if (activeDateKeys.contains(todayKey)) {
      cursor = today;
    } else if (activeDateKeys.contains(yesterdayKey)) {
      cursor = today.subtract(const Duration(days: 1));
    } else {
      return 0;
    }

    var streak = 0;
    while (activeDateKeys.contains(HealthDateUtils.dateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Calculates a neutral 0–100 daily wellness score strictly from tracked
  /// components (equal 25% weight each for steps, hydration, sleep, calories).
  /// Returns 0 if no data is tracked for that day.
  static int calculateDailyWellnessScore({
    required int steps,
    required int stepGoal,
    required int waterMl,
    required int waterGoalMl,
    required double sleepHours,
    required double sleepGoalHours,
    required int caloriesConsumed,
    required int calorieGoal,
  }) {
    if (steps <= 0 && waterMl <= 0 && sleepHours <= 0 && caloriesConsumed <= 0) {
      return 0;
    }

    final stepScore =
        stepGoal > 0 ? (steps / stepGoal).clamp(0.0, 1.0) : 0.0;
    final waterScore =
        waterGoalMl > 0 ? (waterMl / waterGoalMl).clamp(0.0, 1.0) : 0.0;
    final sleepScore = sleepGoalHours > 0
        ? (sleepHours / sleepGoalHours).clamp(0.0, 1.0)
        : 0.0;
    final calorieScore = calorieGoal > 0 && caloriesConsumed > 0
        ? (caloriesConsumed / calorieGoal).clamp(0.0, 1.0)
        : 0.0;

    final average = (stepScore + waterScore + sleepScore + calorieScore) / 4.0;
    return (average * 100).round().clamp(0, 100);
  }

  static double average(Iterable<num> values) {
    final list = values.toList();
    if (list.isEmpty) return 0;
    final sum = list.fold<double>(0, (acc, v) => acc + v.toDouble());
    return sum / list.length;
  }
}
