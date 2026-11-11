
import 'package:flutter/foundation.dart';

class StepData {
  static final ValueNotifier<int> steps = ValueNotifier<int>(7842);

  static const int goal = 10000;

  static void addSteps(int amount) {
    if (amount <= 0) return;
    steps.value += amount;
  }

  static double get progress {
    return (steps.value / goal).clamp(0.0, 1.0);
  }

  static String formatSteps(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ',',
    );
  }
}
