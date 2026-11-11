
import 'package:flutter/foundation.dart';

class GlucoseReading {
  final int value;
  final String type;
  final DateTime date;

  GlucoseReading({
    required this.value,
    required this.type,
    required this.date,
  });
}

class GlucoseData {
  static final ValueNotifier<List<GlucoseReading>> readings =
  ValueNotifier([
    GlucoseReading(
      value: 95,
      type: 'Before meal',
      date: DateTime.now().subtract(const Duration(days: 6)),
    ),
    GlucoseReading(
      value: 102,
      type: 'After meal',
      date: DateTime.now().subtract(const Duration(days: 5)),
    ),
    GlucoseReading(
      value: 91,
      type: 'Fasting',
      date: DateTime.now().subtract(const Duration(days: 4)),
    ),
    GlucoseReading(
      value: 98,
      type: 'Before meal',
      date: DateTime.now().subtract(const Duration(days: 3)),
    ),
    GlucoseReading(
      value: 106,
      type: 'After meal',
      date: DateTime.now().subtract(const Duration(days: 2)),
    ),
    GlucoseReading(
      value: 94,
      type: 'Fasting',
      date: DateTime.now().subtract(const Duration(days: 1)),
    ),
    GlucoseReading(
      value: 92,
      type: 'Fasting',
      date: DateTime.now(),
    ),
  ]);

  static void addReading(int value, String type) {
    readings.value = [
      ...readings.value,
      GlucoseReading(
        value: value,
        type: type,
        date: DateTime.now(),
      ),
    ];
  }
}
