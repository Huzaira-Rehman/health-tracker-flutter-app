import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_records.dart';
import '../utils/date_utils.dart';

/// Firestore service for manual food diary and nutrition records.
class NutritionService {
  final FirebaseFirestore _firestore;

  NutritionService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _foodCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('food_entries');

  Stream<List<FoodEntry>> watchFoodEntries(String uid, {int limit = 200}) {
    return _foodCol(uid)
        .orderBy('recordedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => FoodEntry.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<FoodEntry> addFoodEntry({
    required String uid,
    required String name,
    required String servingSize,
    required String mealType,
    required int calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    double fiberG = 0,
    double sugarG = 0,
    DateTime? recordedAt,
  }) async {
    if (name.trim().isEmpty) {
      throw ArgumentError('Food name is required.');
    }
    if (calories < 0) {
      throw ArgumentError('Calories cannot be negative.');
    }

    final when = recordedAt ?? DateTime.now();
    final docRef = _foodCol(uid).doc();
    final entry = FoodEntry(
      id: docRef.id,
      uid: uid,
      name: name.trim(),
      servingSize: servingSize.trim(),
      mealType: mealType,
      calories: calories,
      proteinG: proteinG < 0 ? 0 : proteinG,
      carbsG: carbsG < 0 ? 0 : carbsG,
      fatG: fatG < 0 ? 0 : fatG,
      fiberG: fiberG < 0 ? 0 : fiberG,
      sugarG: sugarG < 0 ? 0 : sugarG,
      dateKey: HealthDateUtils.dateKey(when),
      recordedAt: when,
      updatedAt: DateTime.now(),
    );
    await docRef.set(entry.toMap());
    return entry;
  }

  Future<void> updateFoodEntry(FoodEntry entry) {
    return _foodCol(entry.uid).doc(entry.id).update(entry.toMap());
  }

  CollectionReference<Map<String, dynamic>> _historyCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('food_analysis_history');

  Stream<List<FoodAnalysisHistoryRecord>> watchFoodAnalysisHistory(
    String uid, {
    int limit = 100,
  }) {
    return _historyCol(uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) => FoodAnalysisHistoryRecord.fromMap(doc.id, doc.data()),
              )
              .toList(),
        );
  }

  Future<FoodAnalysisHistoryRecord> saveFoodAnalysisHistory({
    required String uid,
    required String mealType,
    required int itemCount,
    required int totalCalories,
    required double totalProteinG,
    required double totalCarbsG,
    required double totalFatG,
    required List<String> itemNames,
    required bool isUncertain,
    String? source,
  }) async {
    final now = DateTime.now();
    final docRef = _historyCol(uid).doc();
    final record = FoodAnalysisHistoryRecord(
      id: docRef.id,
      uid: uid,
      mealType: mealType,
      itemCount: itemCount < 0 ? 0 : itemCount,
      totalCalories: totalCalories < 0 ? 0 : totalCalories,
      totalProteinG: totalProteinG < 0 ? 0 : totalProteinG,
      totalCarbsG: totalCarbsG < 0 ? 0 : totalCarbsG,
      totalFatG: totalFatG < 0 ? 0 : totalFatG,
      itemNames: itemNames.take(20).toList(),
      isUncertain: isUncertain,
      source: source,
      dateKey: HealthDateUtils.dateKey(now),
      createdAt: now,
    );
    await docRef.set(record.toMap());
    return record;
  }

  Future<void> deleteFoodAnalysisHistory(String uid, String id) {
    return _historyCol(uid).doc(id).delete();
  }

  Future<void> deleteFoodEntry(String uid, String id) {
    return _foodCol(uid).doc(id).delete();
  }
}
