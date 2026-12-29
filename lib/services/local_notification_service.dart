import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/user_profile_model.dart';
import '../utils/date_utils.dart';

/// Metadata for a scheduled daily local reminder tracked so delivered/due
/// reminders can be persisted to Firestore without creating duplicates.
class ScheduledReminderRecord {
  final int id;
  final String title;
  final String body;
  final String type;
  final int hour;
  final int minute;
  final int enabledAtMs;

  const ScheduledReminderRecord({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.hour,
    required this.minute,
    required this.enabledAtMs,
  });

  DateTime get enabledAt =>
      DateTime.fromMillisecondsSinceEpoch(enabledAtMs).toLocal();

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type,
    'hour': hour,
    'minute': minute,
    'enabledAtMs': enabledAtMs,
  };

  factory ScheduledReminderRecord.fromJson(Map<String, dynamic> json) {
    return ScheduledReminderRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? 'Health reminder',
      body: json['body'] as String? ?? '',
      type: json['type'] as String? ?? 'steps',
      hour: (json['hour'] as num?)?.toInt() ?? 9,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      enabledAtMs:
          (json['enabledAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }
}

/// A real notification ready to be persisted to Firestore.
class DueLocalNotification {
  final String id;
  final String title;
  final String message;
  final String type;
  final DateTime createdAt;

  const DueLocalNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
  });
}

typedef NotificationPersistCallback = Future<void> Function({
  required String id,
  required String title,
  required String message,
  required String type,
  required DateTime createdAt,
});

/// Real local device reminder service powered by `flutter_local_notifications`.
///
/// Uses deterministic notification IDs so re-syncing reminders never creates
/// duplicates, and uses `inexactAllowWhileIdle` so reminders work on Android
/// without requiring the restricted exact-alarm permission.
///
/// Also bridges active, tapped, and due scheduled reminders into Firestore
/// (`users/{uid}/notifications`) with per-user deduplication so system
/// notifications are visible inside the in-app Notifications Center.
class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  static const int waterMorningId = 1001;
  static const int waterAfternoonId = 1002;
  static const int waterEveningId = 1003;
  static const int medicineDefaultId = 2001;
  static const int sleepReminderId = 3001;
  static const int workoutReminderId = 4001;
  static const int generalHealthId = 5001;

  static const String _waterChannelId = 'health_tracker_water';
  static const String _medicineChannelId = 'health_tracker_medicine';
  static const String _sleepChannelId = 'health_tracker_sleep';
  static const String _workoutChannelId = 'health_tracker_workout';
  static const String _generalChannelId = 'health_tracker_general';

  static const String _scheduledPrefsPrefix = 'ht_scheduled_reminders_';
  static const String _syncedIdsPrefsPrefix = 'ht_synced_notif_ids_';
  static const int _maxSyncedIds = 500;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  NotificationPersistCallback? _onPersist;
  String? Function()? _activeUidProvider;

  bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Registers the persistence bridge so tapped/active/due local notifications
  /// are saved directly into the authenticated user's Firestore subcollection.
  void configurePersistence({
    required String? Function() activeUidProvider,
    required NotificationPersistCallback onPersist,
  }) {
    _activeUidProvider = activeUidProvider;
    _onPersist = onPersist;
  }

  Future<void> initialize() async {
    if (_initialized || !isSupportedPlatform) return;

    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );
    _initialized = true;

    try {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      final response = launchDetails?.notificationResponse;
      if (launchDetails?.didNotificationLaunchApp == true && response != null) {
        await _handleNotificationResponse(response);
      }
    } catch (_) {
      // Non-fatal if platform launch details are unavailable.
    }
  }

  Future<void> _handleNotificationResponse(NotificationResponse response) async {
    final uid = _activeUidProvider?.call();
    final onPersist = _onPersist;
    if (uid == null || uid.isEmpty || onPersist == null) return;

    final parsed = parsePayload(response.payload, fallbackId: response.id);
    final now = DateTime.now();
    final notifId = buildDedupeId(
      parsed.id ?? response.id ?? now.millisecondsSinceEpoch,
      now,
    );

    await _persistOnce(
      uid: uid,
      item: DueLocalNotification(
        id: notifId,
        title: parsed.title,
        message: parsed.message,
        type: parsed.type,
        createdAt: now,
      ),
      onPersist: onPersist,
    );
  }

  /// Parses structured JSON payload attached to scheduled local notifications.
  static ({int? id, String title, String message, String type}) parsePayload(
    String? payload, {
    int? fallbackId,
  }) {
    if (payload != null && payload.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map<String, dynamic>) {
          final id = (decoded['id'] as num?)?.toInt() ?? fallbackId;
          final type = (decoded['type'] as String?)?.trim().isNotEmpty == true
              ? (decoded['type'] as String).trim()
              : inferTypeFromNotification(id: id);
          final title = (decoded['title'] as String?)?.trim().isNotEmpty == true
              ? (decoded['title'] as String).trim()
              : defaultTitleForType(type);
          final message = (decoded['body'] as String?)?.trim() ?? '';
          return (id: id, title: title, message: message, type: type);
        }
      } catch (_) {
        final inferredType = payload.trim();
        if (const {'water', 'medicine', 'sleep', 'workout', 'steps'}
            .contains(inferredType)) {
          return (
            id: fallbackId,
            title: defaultTitleForType(inferredType),
            message: 'Opened from reminder notification.',
            type: inferredType,
          );
        }
      }
    }

    final type = inferTypeFromNotification(id: fallbackId);
    return (
      id: fallbackId,
      title: defaultTitleForType(type),
      message: 'Opened from reminder notification.',
      type: type,
    );
  }

  static String inferTypeFromNotification({
    int? id,
    String? channelId,
    String? title,
  }) {
    if (channelId != null) {
      if (channelId.contains('water')) return 'water';
      if (channelId.contains('medicine')) return 'medicine';
      if (channelId.contains('sleep')) return 'sleep';
      if (channelId.contains('workout')) return 'workout';
    }
    if (id != null) {
      if (id == waterMorningId ||
          id == waterAfternoonId ||
          id == waterEveningId) {
        return 'water';
      }
      if (id == medicineDefaultId || (id >= 20000 && id < 70000)) {
        return 'medicine';
      }
      if (id == sleepReminderId) return 'sleep';
      if (id == workoutReminderId) return 'workout';
    }
    final lower = (title ?? '').toLowerCase();
    if (lower.contains('water') || lower.contains('hydrat')) return 'water';
    if (lower.contains('medicine') || lower.contains('dose')) return 'medicine';
    if (lower.contains('sleep') || lower.contains('bedtime')) return 'sleep';
    if (lower.contains('workout') || lower.contains('movement')) {
      return 'workout';
    }
    return 'steps';
  }

  static String defaultTitleForType(String type) {
    switch (type) {
      case 'water':
        return 'Hydration reminder';
      case 'medicine':
        return 'Medicine check-in';
      case 'sleep':
        return 'Sleep check-in';
      case 'workout':
        return 'Movement reminder';
      default:
        return 'Daily health check-in';
    }
  }

  static String buildDedupeId(int notificationId, DateTime date) =>
      'local_${notificationId}_${HealthDateUtils.dateKey(date)}';

  Future<bool> requestPermission() async {
    if (!isSupportedPlatform) return false;
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Computes the next local occurrence of [hour]:[minute] strictly in the
  /// future relative to [now]. Exported for unit testing.
  static DateTime nextInstanceOfTime({
    required int hour,
    required int minute,
    DateTime? now,
  }) {
    final base = (now ?? DateTime.now()).toLocal();
    var scheduled = DateTime(base.year, base.month, base.day, hour, minute);
    if (!scheduled.isAfter(base)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Pure helper returning scheduled reminders whose time for [now]'s local
  /// calendar day has already passed since [ScheduledReminderRecord.enabledAt]
  /// and whose deterministic ID is not yet in [alreadyRecordedIds].
  static List<DueLocalNotification> computeDueReminders({
    required List<ScheduledReminderRecord> reminders,
    required DateTime now,
    required Set<String> alreadyRecordedIds,
  }) {
    final localNow = now.toLocal();
    final due = <DueLocalNotification>[];
    for (final reminder in reminders) {
      if (reminder.id <= 0 || reminder.title.trim().isEmpty) continue;
      final scheduledToday = DateTime(
        localNow.year,
        localNow.month,
        localNow.day,
        reminder.hour,
        reminder.minute,
      );
      if (scheduledToday.isAfter(localNow)) continue;
      if (scheduledToday.isBefore(reminder.enabledAt)) continue;
      final dedupeId = buildDedupeId(reminder.id, localNow);
      if (alreadyRecordedIds.contains(dedupeId)) continue;
      due.add(
        DueLocalNotification(
          id: dedupeId,
          title: reminder.title,
          message: reminder.body,
          type: reminder.type,
          createdAt: scheduledToday,
        ),
      );
    }
    return due;
  }

  String _encodePayload({
    required int id,
    required String title,
    required String body,
    required String type,
  }) {
    return jsonEncode({
      'id': id,
      'title': title,
      'body': body,
      'type': type,
    });
  }

  Future<void> _scheduleDaily({
    required int id,
    required String channelId,
    required String channelName,
    required String channelDescription,
    required String title,
    required String body,
    required String type,
    required int hour,
    required int minute,
  }) async {
    final nextLocal = nextInstanceOfTime(hour: hour, minute: minute);
    final scheduledTz = tz.TZDateTime.from(nextLocal.toUtc(), tz.UTC);

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledTz,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      payload: _encodePayload(id: id, title: title, body: body, type: type),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelReminder(int id) async {
    if (!isSupportedPlatform) return;
    await initialize();
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAllReminders({String? uid}) async {
    final activeUid = uid ?? _activeUidProvider?.call();
    if (activeUid != null && activeUid.isNotEmpty) {
      await _saveScheduledReminders(activeUid, const []);
    }
    if (!isSupportedPlatform) return;
    await initialize();
    await _plugin.cancelAll();
  }

  /// Synchronizes all scheduled local reminders with [settings] and records
  /// their schedule metadata so due notifications are persisted to Firestore.
  /// Returns true if permission is granted (or all reminders are disabled).
  Future<bool> syncFromSettings(UserSettings settings, {String? uid}) async {
    final activeUid = uid ?? _activeUidProvider?.call();
    if (activeUid != null && activeUid.isNotEmpty) {
      await recordEnabledReminders(activeUid, settings);
    }

    if (!isSupportedPlatform) return false;
    await initialize();

    final anyEnabled = settings.pushNotifications ||
        settings.waterReminders ||
        settings.medicineReminders ||
        settings.workoutReminders ||
        settings.healthTips;

    if (!anyEnabled) {
      await cancelAllReminders(uid: activeUid);
      return true;
    }

    final permitted = await requestPermission();
    if (!permitted) return false;

    // Water reminders (3 gentle daily checkpoints)
    if (settings.waterReminders) {
      await _scheduleDaily(
        id: waterMorningId,
        channelId: _waterChannelId,
        channelName: 'Hydration reminders',
        channelDescription: 'Daily reminders to log water intake',
        title: 'Hydration reminder',
        body: 'Have a glass of water to start your morning well.',
        type: 'water',
        hour: 9,
        minute: 30,
      );
      await _scheduleDaily(
        id: waterAfternoonId,
        channelId: _waterChannelId,
        channelName: 'Hydration reminders',
        channelDescription: 'Daily reminders to log water intake',
        title: 'Hydration reminder',
        body: 'Check in and log your afternoon water intake.',
        type: 'water',
        hour: 14,
        minute: 30,
      );
      await _scheduleDaily(
        id: waterEveningId,
        channelId: _waterChannelId,
        channelName: 'Hydration reminders',
        channelDescription: 'Daily reminders to log water intake',
        title: 'Hydration reminder',
        body: 'Finish strong with your evening hydration goal.',
        type: 'water',
        hour: 19,
        minute: 0,
      );
    } else {
      await _plugin.cancel(id: waterMorningId);
      await _plugin.cancel(id: waterAfternoonId);
      await _plugin.cancel(id: waterEveningId);
    }

    // Medicine reminder (neutral privacy-safe text — no medicine name exposed)
    if (settings.medicineReminders) {
      await _scheduleDaily(
        id: medicineDefaultId,
        channelId: _medicineChannelId,
        channelName: 'Medicine reminders',
        channelDescription: 'Daily reminders to check your medicine schedule',
        title: 'Medicine check-in',
        body: 'Open Health Tracker to review your scheduled items.',
        type: 'medicine',
        hour: 8,
        minute: 0,
      );
    } else {
      await _plugin.cancel(id: medicineDefaultId);
    }

    // Sleep reminder (linked to general push/health reminders)
    if (settings.pushNotifications) {
      await _scheduleDaily(
        id: sleepReminderId,
        channelId: _sleepChannelId,
        channelName: 'Sleep reminders',
        channelDescription: 'Evening reminders to log bedtime',
        title: 'Sleep check-in',
        body: 'Winding down soon? Remember to log tonight\'s sleep.',
        type: 'sleep',
        hour: 22,
        minute: 0,
      );
    } else {
      await _plugin.cancel(id: sleepReminderId);
    }

    // Workout reminder
    if (settings.workoutReminders) {
      await _scheduleDaily(
        id: workoutReminderId,
        channelId: _workoutChannelId,
        channelName: 'Workout reminders',
        channelDescription: 'Daily reminders for planned movement',
        title: 'Movement reminder',
        body: 'Ready for a walk or quick workout today?',
        type: 'workout',
        hour: 17,
        minute: 30,
      );
    } else {
      await _plugin.cancel(id: workoutReminderId);
    }

    // General wellness check-in
    if (settings.healthTips) {
      await _scheduleDaily(
        id: generalHealthId,
        channelId: _generalChannelId,
        channelName: 'Wellness check-ins',
        channelDescription: 'Occasional daily health tracking reminders',
        title: 'Daily health check-in',
        body: 'Take a minute to log today\'s steps, mood, and meals.',
        type: 'steps',
        hour: 20,
        minute: 0,
      );
    } else {
      await _plugin.cancel(id: generalHealthId);
    }

    return true;
  }

  /// Stores metadata for all enabled global daily reminders without prompting
  /// OS notification permissions or fabricating past notifications.
  Future<void> recordEnabledReminders(String uid, UserSettings settings) async {
    final existing = await _loadScheduledReminders(uid);
    final existingById = {for (final r in existing) r.id: r};
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    // Preserve custom medicine reminders (IDs >= 20000).
    final updated = <ScheduledReminderRecord>[
      ...existing.where((r) => r.id >= 20000),
    ];

    void addIfEnabled(
      bool enabled, {
      required int id,
      required String title,
      required String body,
      required String type,
      required int hour,
      required int minute,
    }) {
      if (!enabled) return;
      final prev = existingById[id];
      updated.add(
        ScheduledReminderRecord(
          id: id,
          title: title,
          body: body,
          type: type,
          hour: hour,
          minute: minute,
          enabledAtMs: prev?.enabledAtMs ?? nowMs,
        ),
      );
    }

    addIfEnabled(
      settings.waterReminders,
      id: waterMorningId,
      title: 'Hydration reminder',
      body: 'Have a glass of water to start your morning well.',
      type: 'water',
      hour: 9,
      minute: 30,
    );
    addIfEnabled(
      settings.waterReminders,
      id: waterAfternoonId,
      title: 'Hydration reminder',
      body: 'Check in and log your afternoon water intake.',
      type: 'water',
      hour: 14,
      minute: 30,
    );
    addIfEnabled(
      settings.waterReminders,
      id: waterEveningId,
      title: 'Hydration reminder',
      body: 'Finish strong with your evening hydration goal.',
      type: 'water',
      hour: 19,
      minute: 0,
    );
    addIfEnabled(
      settings.medicineReminders,
      id: medicineDefaultId,
      title: 'Medicine check-in',
      body: 'Open Health Tracker to review your scheduled items.',
      type: 'medicine',
      hour: 8,
      minute: 0,
    );
    addIfEnabled(
      settings.pushNotifications,
      id: sleepReminderId,
      title: 'Sleep check-in',
      body: 'Winding down soon? Remember to log tonight\'s sleep.',
      type: 'sleep',
      hour: 22,
      minute: 0,
    );
    addIfEnabled(
      settings.workoutReminders,
      id: workoutReminderId,
      title: 'Movement reminder',
      body: 'Ready for a walk or quick workout today?',
      type: 'workout',
      hour: 17,
      minute: 30,
    );
    addIfEnabled(
      settings.healthTips,
      id: generalHealthId,
      title: 'Daily health check-in',
      body: 'Take a minute to log today\'s steps, mood, and meals.',
      type: 'steps',
      hour: 20,
      minute: 0,
    );

    await _saveScheduledReminders(uid, updated);
  }

  /// Syncs any active Android system notifications in the tray and any enabled
  /// scheduled reminders that have genuinely become due today into Firestore,
  /// deduplicating by per-user ID so restarts never create duplicates or
  /// resurrect deleted/read notifications.
  Future<int> syncDeliveredAndDueNotifications({
    required String uid,
    NotificationPersistCallback? onPersist,
  }) async {
    final persist = onPersist ?? _onPersist;
    if (uid.trim().isEmpty || persist == null) return 0;

    final now = DateTime.now();
    var persistedCount = 0;

    // 1. Capture active system notifications currently visible in Android tray.
    if (isSupportedPlatform) {
      try {
        await initialize();
        final active = await _plugin.getActiveNotifications();
        for (final notif in active) {
          final id = notif.id;
          final title = notif.title?.trim() ?? '';
          final body = (notif.bigText?.trim().isNotEmpty == true)
              ? notif.bigText!.trim()
              : (notif.body?.trim() ?? '');
          if (id == null || title.isEmpty) continue;
          final type = inferTypeFromNotification(
            id: id,
            channelId: notif.channelId,
            title: title,
          );
          final created = await _persistOnce(
            uid: uid,
            item: DueLocalNotification(
              id: buildDedupeId(id, now),
              title: title,
              message: body,
              type: type,
              createdAt: now,
            ),
            onPersist: persist,
          );
          if (created) persistedCount++;
        }
      } catch (_) {
        // Non-fatal if OS restricts reading active notifications.
      }
    }

    // 2. Capture any enabled scheduled daily reminders that became due today
    //    after they were enabled (handles dismissed system notifications).
    final reminders = await _loadScheduledReminders(uid);
    if (reminders.isNotEmpty) {
      final syncedIds = await _loadSyncedIds(uid);
      final due = computeDueReminders(
        reminders: reminders,
        now: now,
        alreadyRecordedIds: syncedIds,
      );
      for (final item in due) {
        final created = await _persistOnce(
          uid: uid,
          item: item,
          onPersist: persist,
        );
        if (created) persistedCount++;
      }
    }

    return persistedCount;
  }

  Future<bool> _persistOnce({
    required String uid,
    required DueLocalNotification item,
    required NotificationPersistCallback onPersist,
  }) async {
    final syncedIds = await _loadSyncedIds(uid);
    if (syncedIds.contains(item.id)) return false;

    try {
      await onPersist(
        id: item.id,
        title: item.title,
        message: item.message,
        type: item.type,
        createdAt: item.createdAt,
      );
      syncedIds.add(item.id);
      await _saveSyncedIds(uid, syncedIds);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<ScheduledReminderRecord>> _loadScheduledReminders(
    String uid,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_scheduledPrefsPrefix$uid');
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => ScheduledReminderRecord.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveScheduledReminders(
    String uid,
    List<ScheduledReminderRecord> reminders,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_scheduledPrefsPrefix$uid',
      jsonEncode(reminders.map((r) => r.toJson()).toList()),
    );
  }

  Future<Set<String>> _loadSyncedIds(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('$_syncedIdsPrefsPrefix$uid') ?? const [];
    return list.toSet();
  }

  Future<void> _saveSyncedIds(String uid, Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final list = ids.toList();
    final trimmed = list.length > _maxSyncedIds
        ? list.sublist(list.length - _maxSyncedIds)
        : list;
    await prefs.setStringList('$_syncedIdsPrefsPrefix$uid', trimmed);
  }

  /// Generates a stable positive notification ID for a medicine document ID.
  static int medicineNotificationId(String docId) =>
      20000 + (docId.hashCode.abs() % 50000);

  Future<void> scheduleMedicineReminder({
    required String docId,
    required int hour,
    required int minute,
    String? uid,
  }) async {
    final id = medicineNotificationId(docId);
    final activeUid = uid ?? _activeUidProvider?.call();
    if (activeUid != null && activeUid.isNotEmpty) {
      final existing = await _loadScheduledReminders(activeUid);
      final updated = existing.where((r) => r.id != id).toList()
        ..add(
          ScheduledReminderRecord(
            id: id,
            title: 'Medicine check-in',
            body: 'Open Health Tracker to mark your scheduled dose.',
            type: 'medicine',
            hour: hour,
            minute: minute,
            enabledAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      await _saveScheduledReminders(activeUid, updated);
    }

    if (!isSupportedPlatform) return;
    await initialize();
    await _scheduleDaily(
      id: id,
      channelId: _medicineChannelId,
      channelName: 'Medicine reminders',
      channelDescription: 'Scheduled reminders for user-entered medicines',
      title: 'Medicine check-in',
      body: 'Open Health Tracker to mark your scheduled dose.',
      type: 'medicine',
      hour: hour,
      minute: minute,
    );
  }

  Future<void> cancelMedicineReminder(String docId, {String? uid}) async {
    final id = medicineNotificationId(docId);
    final activeUid = uid ?? _activeUidProvider?.call();
    if (activeUid != null && activeUid.isNotEmpty) {
      final existing = await _loadScheduledReminders(activeUid);
      await _saveScheduledReminders(
        activeUid,
        existing.where((r) => r.id != id).toList(),
      );
    }
    await cancelReminder(id);
  }
}
