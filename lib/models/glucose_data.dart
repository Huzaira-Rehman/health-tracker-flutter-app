import 'package:flutter/foundation.dart';

import 'health_records.dart';

class GlucoseReading {
  final String id;
  final int value;
  final String type;
  final DateTime date;

  GlucoseReading({
    this.id = '',
    required this.value,
    required this.type,
    required this.date,
  });
}

/// Reactive facade synced from Firestore via `HealthRepository`.
/// Starts empty when no glucose readings exist (no fake demo data).
class GlucoseData {
  static final ValueNotifier<List<GlucoseReading>> readings =
      ValueNotifier<List<GlucoseReading>>(const []);

  static void syncFromRepository(List<VitalRecord> records) {
    readings.value = records
        .map(
          (r) => GlucoseReading(
            id: r.id,
            value: r.value.round(),
            type: r.context ?? 'Random',
            date: r.recordedAt,
          ),
        )
        .toList();
  }

  static void addReading(int value, String type) {
    readings.value = [
      GlucoseReading(
        value: value,
        type: type,
        date: DateTime.now(),
      ),
      ...readings.value,
    ];
  }
}
