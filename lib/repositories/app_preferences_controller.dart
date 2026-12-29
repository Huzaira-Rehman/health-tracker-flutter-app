import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile_model.dart';

/// Persists UI-level preferences locally via `SharedPreferences` for instant
/// cold-start restoration (theme, units, biometric lock, reminder flags) and
/// stays synchronized with Firestore `users/{uid}.settings`.
///
/// The app interface is strictly English-only.
class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController._();

  static final AppPreferencesController instance = AppPreferencesController._();

  static const _kThemeMode = 'pref_theme_mode';
  static const _kUnitSystem = 'pref_unit_system';
  static const _kBiometricLock = 'pref_biometric_lock';
  static const _kPushNotifications = 'pref_push_notifications';
  static const _kMedicineReminders = 'pref_medicine_reminders';
  static const _kWaterReminders = 'pref_water_reminders';
  static const _kWorkoutReminders = 'pref_workout_reminders';
  static const _kHealthTips = 'pref_health_tips';
  // Stored strictly locally on-device (never synced to Firestore) for
  // zero-cost Spark university demos using a user-supplied free-tier key.
  static const _kGeminiApiKey = 'pref_gemini_api_key';

  SharedPreferences? _prefs;
  bool _loaded = false;

  String _themeMode = 'Light';
  String _unitSystem = 'Metric';
  bool _biometricLock = false;
  bool _pushNotifications = true;
  bool _medicineReminders = true;
  bool _waterReminders = true;
  bool _workoutReminders = false;
  bool _healthTips = true;
  String _geminiApiKey = '';

  bool get isLoaded => _loaded;
  String get themeMode => _themeMode;
  String get unitSystem => _unitSystem;
  bool get isImperial => _unitSystem == 'Imperial';
  bool get biometricLock => _biometricLock;
  bool get pushNotifications => _pushNotifications;
  bool get medicineReminders => _medicineReminders;
  bool get waterReminders => _waterReminders;
  bool get workoutReminders => _workoutReminders;
  bool get healthTips => _healthTips;
  String get geminiApiKey => _geminiApiKey;
  bool get hasGeminiApiKey => _geminiApiKey.trim().isNotEmpty;

  ThemeMode get flutterThemeMode {
    switch (_themeMode) {
      case 'Dark':
        return ThemeMode.dark;
      case 'System':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  UserSettings toUserSettings() => UserSettings(
    pushNotifications: _pushNotifications,
    medicineReminders: _medicineReminders,
    waterReminders: _waterReminders,
    workoutReminders: _workoutReminders,
    biometricLock: _biometricLock,
    healthTips: _healthTips,
    unitSystem: _unitSystem,
    language: 'English',
    themeMode: _themeMode,
  );

  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;
    _themeMode = _normalizeTheme(prefs.getString(_kThemeMode));
    _unitSystem = _normalizeUnit(prefs.getString(_kUnitSystem));
    _biometricLock = prefs.getBool(_kBiometricLock) ?? false;
    _pushNotifications = prefs.getBool(_kPushNotifications) ?? true;
    _medicineReminders = prefs.getBool(_kMedicineReminders) ?? true;
    _waterReminders = prefs.getBool(_kWaterReminders) ?? true;
    _workoutReminders = prefs.getBool(_kWorkoutReminders) ?? false;
    _healthTips = prefs.getBool(_kHealthTips) ?? true;
    _geminiApiKey = sanitizeGeminiApiKey(prefs.getString(_kGeminiApiKey) ?? '');
    _loaded = true;
    notifyListeners();
  }

  Future<void> applyFromUserSettings(UserSettings settings) async {
    await _saveAll(
      themeMode: _normalizeTheme(settings.themeMode),
      unitSystem: _normalizeUnit(settings.unitSystem),
      biometricLock: settings.biometricLock,
      pushNotifications: settings.pushNotifications,
      medicineReminders: settings.medicineReminders,
      waterReminders: settings.waterReminders,
      workoutReminders: settings.workoutReminders,
      healthTips: settings.healthTips,
    );
  }

  Future<void> setThemeMode(String value) async {
    final normalized = _normalizeTheme(value);
    if (_themeMode == normalized) return;
    _themeMode = normalized;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kThemeMode, normalized);
    notifyListeners();
  }

  Future<void> setUnitSystem(String value) async {
    final normalized = _normalizeUnit(value);
    if (_unitSystem == normalized) return;
    _unitSystem = normalized;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kUnitSystem, normalized);
    notifyListeners();
  }

  Future<void> setBiometricLock(bool value) async {
    _biometricLock = value;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricLock, value);
    notifyListeners();
  }

  /// Normalizes a pasted API key by stripping surrounding quotes and whitespace.
  static String sanitizeGeminiApiKey(String raw) {
    var cleaned = raw.trim();
    if ((cleaned.startsWith('"') && cleaned.endsWith('"')) ||
        (cleaned.startsWith("'") && cleaned.endsWith("'"))) {
      cleaned = cleaned.substring(1, cleaned.length - 1).trim();
    }
    return cleaned.replaceAll(RegExp(r'\s+'), '');
  }

  /// Stores a free-tier Google AI Studio Gemini API key locally on-device only.
  /// Passing an empty string clears the stored key.
  Future<void> setGeminiApiKey(String value) async {
    final trimmed = sanitizeGeminiApiKey(value);
    _geminiApiKey = trimmed;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    if (trimmed.isEmpty) {
      await prefs.remove(_kGeminiApiKey);
    } else {
      await prefs.setString(_kGeminiApiKey, trimmed);
    }
    notifyListeners();
  }

  Future<void> _saveAll({
    required String themeMode,
    required String unitSystem,
    required bool biometricLock,
    required bool pushNotifications,
    required bool medicineReminders,
    required bool waterReminders,
    required bool workoutReminders,
    required bool healthTips,
  }) async {
    _themeMode = themeMode;
    _unitSystem = unitSystem;
    _biometricLock = biometricLock;
    _pushNotifications = pushNotifications;
    _medicineReminders = medicineReminders;
    _waterReminders = waterReminders;
    _workoutReminders = workoutReminders;
    _healthTips = healthTips;

    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kThemeMode, themeMode);
    await prefs.setString(_kUnitSystem, unitSystem);
    await prefs.setBool(_kBiometricLock, biometricLock);
    await prefs.setBool(_kPushNotifications, pushNotifications);
    await prefs.setBool(_kMedicineReminders, medicineReminders);
    await prefs.setBool(_kWaterReminders, waterReminders);
    await prefs.setBool(_kWorkoutReminders, workoutReminders);
    await prefs.setBool(_kHealthTips, healthTips);
    notifyListeners();
  }

  static String _normalizeTheme(String? raw) {
    if (raw == 'Dark' || raw == 'System') return raw!;
    return 'Light';
  }

  static String _normalizeUnit(String? raw) {
    return raw == 'Imperial' ? 'Imperial' : 'Metric';
  }
}
