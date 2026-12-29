
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/user_profile_model.dart';
import '../repositories/app_preferences_controller.dart';
import '../repositories/auth_repository.dart';
import '../repositories/health_repository.dart';
import '../services/biometric_lock_service.dart';
import '../services/food_recognition_service.dart';
import '../services/local_notification_service.dart';
import '../utils/app_themes.dart';
import '../utils/error_messages.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onBack;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenConnectedDevices;
  final VoidCallback? onLogout;

  const SettingsScreen({
    super.key,
    required this.onBack,
    this.onOpenNotifications,
    this.onOpenConnectedDevices,
    this.onLogout,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color orange = Color(0xFFFF663B);
  static Color get dark => AppColors.dynamicText(const Color(0xFF263344));
  static Color get grey => AppColors.dynamicMuted(const Color(0xFF84909D));
  static Color get bg => AppColors.dynamicBackground(const Color(0xFFF7F8FA));
  static Color get peach => AppColors.dynamicPeach(const Color(0xFFFFF1EB));

  bool pushNotifications = true;
  bool medicineReminders = true;
  bool waterReminders = true;
  bool workoutReminders = false;
  bool biometricLock = false;
  bool healthTips = true;

  String selectedUnit = 'Metric';
  String selectedLanguage = 'English';
  String selectedTheme = 'Light';

  @override
  void initState() {
    super.initState();
    final saved = HealthRepository.instance.settings;
    final local = AppPreferencesController.instance;
    pushNotifications = saved.pushNotifications;
    medicineReminders = saved.medicineReminders;
    waterReminders = saved.waterReminders;
    workoutReminders = saved.workoutReminders;
    biometricLock = local.isLoaded ? local.biometricLock : saved.biometricLock;
    healthTips = saved.healthTips;
    selectedUnit = local.isLoaded ? local.unitSystem : saved.unitSystem;
    selectedLanguage = 'English';
    selectedTheme = local.isLoaded ? local.themeMode : saved.themeMode;
  }

  UserSettings get _currentSettings => UserSettings(
    pushNotifications: pushNotifications,
    medicineReminders: medicineReminders,
    waterReminders: waterReminders,
    workoutReminders: workoutReminders,
    biometricLock: biometricLock,
    healthTips: healthTips,
    unitSystem: selectedUnit,
    language: 'English',
    themeMode: selectedTheme,
  );

  Future<void> _persistSettings({bool syncNotifications = false}) async {
    try {
      final updated = _currentSettings;
      await HealthRepository.instance.updateSettings(updated);
      if (syncNotifications) {
        final ok = await LocalNotificationService.instance
            .syncFromSettings(updated, uid: HealthRepository.instance.uid);
        if (!mounted) return;
        if (!ok && LocalNotificationService.instance.isSupportedPlatform) {
          showMessage(
            'Notification permission denied. Enable notifications in Android settings for reminders.',
          );
        }
      }
    } catch (error) {
      if (!mounted) return;
      showMessage(ErrorMessages.fromFirestore(error));
    }
  }

  Future<void> _showDeleteAccountDialog() async {
    final userEmail = AuthRepository.instance.currentUser?.email ?? '';
    final passwordController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.card(dialogContext),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Delete account?',
            style: TextStyle(
              color: AppColors.textPrimary(dialogContext),
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This permanently deletes your Health Tracker profile and all saved health records for $userEmail. Enter your password to confirm.',
                style: TextStyle(
                  color: AppColors.textMuted(dialogContext),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                'Delete permanently',
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );

    final password = passwordController.text;
    passwordController.dispose();
    if (confirmed != true || !mounted) return;
    if (password.isEmpty) {
      showMessage('Please enter your password to confirm account deletion.');
      return;
    }

    try {
      await AuthRepository.instance.deleteAccount(
        email: userEmail,
        password: password,
      );
      await AppPreferencesController.instance.setBiometricLock(false);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      showMessage(ErrorMessages.fromAuth(error));
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: orange,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void showSelection({
    required String title,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.dynamicCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(23),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3E6E9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
                const SizedBox(height: 15),
                ...options.map((option) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      option,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: dark,
                      ),
                    ),
                    trailing: option == selected
                        ? const Icon(
                      Icons.check_circle_rounded,
                      color: orange,
                    )
                        : Icon(
                      Icons.circle_outlined,
                      color: grey,
                    ),
                    onTap: () {
                      onSelected(option);
                      Navigator.pop(sheetContext);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.dynamicCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Log out?',
            style: TextStyle(
              color: dark,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Are you sure you want to log out of Health Tracker?',
            style: TextStyle(
              color: grey,
              fontSize: 13,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                'Cancel',
                style: TextStyle(color: dark),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);

                if (widget.onLogout != null) {
                  widget.onLogout!();
                } else {
                  showMessage('Logout will be connected later.');
                }
              },
              child: const Text(
                'Log out',
                style: TextStyle(
                  color: orange,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget header() {
    return Row(
      children: [
        InkWell(
          onTap: widget.onBack,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: AppColors.card(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.chevron_left_rounded,
              color: AppColors.textPrimary(context),
              size: 23,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PERSONALIZE YOUR SPACE',
                style: TextStyle(
                  color: AppColors.textMuted(context),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Settings',
                style: TextStyle(
                  color: AppColors.textPrimary(context),
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 39,
          height: 39,
          decoration: BoxDecoration(
            color: AppColors.peach(context),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.settings_outlined,
            color: orange,
            size: 21,
          ),
        ),
      ],
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 23,
        bottom: 11,
      ),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.textPrimary(context),
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget settingContainer(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: AppColors.divider(context),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Column(children: children),
      ),
    );
  }

  Widget tileDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 57,
      endIndent: 13,
      color: Color(0xFFF0F1F3),
    );
  }

  Widget iconBox(IconData icon) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: peach,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        icon,
        color: orange,
        size: 18,
      ),
    );
  }

  Widget navigationTile({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    String? subtitle,
    String? value,
    bool last = false,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 12,
            ),
            child: Row(
              children: [
                iconBox(icon),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: dark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: grey,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (value != null)
                  Text(
                    value,
                    style: TextStyle(
                      color: grey,
                      fontSize: 11,
                    ),
                  ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: grey,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
        if (!last) tileDivider(),
      ],
    );
  }

  Widget switchTile({
    required String title,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
    String? subtitle,
    bool last = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 10,
          ),
          child: Row(
            children: [
              iconBox(icon),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.textPrimary(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: grey,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: Colors.white,
                activeTrackColor: orange,
                inactiveTrackColor:
                const Color(0xFFE1E5E9),
                inactiveThumbColor: Colors.white,
              ),
            ],
          ),
        ),
        if (!last) tileDivider(),
      ],
    );
  }

  Widget notificationsSection() {
    return settingContainer([
      navigationTile(
        title: 'Notifications',
        icon: Icons.notifications_none_rounded,
        subtitle: 'View your health alerts',
        onTap: widget.onOpenNotifications ??
                () => showMessage(
              'Notifications screen coming next!',
            ),
      ),
      switchTile(
        title: 'Sleep & daily reminders',
        icon: Icons.notifications_active_outlined,
        value: pushNotifications,
        onChanged: (value) {
          setState(() => pushNotifications = value);
          _persistSettings(syncNotifications: true);
          showMessage(
            value
                ? 'Local sleep reminder scheduled (remote push requires FCM setup).'
                : 'Sleep reminder cancelled.',
          );
        },
      ),
      switchTile(
        title: 'Medicine reminders',
        icon: Icons.medication_outlined,
        value: medicineReminders,
        onChanged: (value) {
          setState(() => medicineReminders = value);
          _persistSettings(syncNotifications: true);
          showMessage(
            value
                ? 'Daily medicine reminder scheduled at 8:00 AM.'
                : 'Medicine reminder cancelled.',
          );
        },
      ),
      switchTile(
        title: 'Water reminders',
        icon: Icons.water_drop_outlined,
        value: waterReminders,
        onChanged: (value) {
          setState(() => waterReminders = value);
          _persistSettings(syncNotifications: true);
          showMessage(
            value
                ? 'Daily hydration reminders scheduled.'
                : 'Hydration reminders cancelled.',
          );
        },
      ),
      switchTile(
        title: 'Workout reminders',
        icon: Icons.fitness_center_outlined,
        value: workoutReminders,
        onChanged: (value) {
          setState(() => workoutReminders = value);
          _persistSettings(syncNotifications: true);
          showMessage(
            value
                ? 'Daily workout reminder scheduled at 5:30 PM.'
                : 'Workout reminder cancelled.',
          );
        },
        last: true,
      ),
    ]);
  }

  Widget preferencesSection() {
    return settingContainer([
      navigationTile(
        title: 'Measurement units',
        icon: Icons.straighten_rounded,
        value: selectedUnit,
        onTap: () {
          showSelection(
            title: 'Measurement units',
            options: ['Metric', 'Imperial'],
            selected: selectedUnit,
            onSelected: (value) {
              setState(() => selectedUnit = value);
              AppPreferencesController.instance.setUnitSystem(value);
              _persistSettings();
              showMessage('Units switched to $value.');
            },
          );
        },
      ),
      navigationTile(
        title: 'Language',
        icon: Icons.language_rounded,
        value: 'English',
        onTap: () {
          showSelection(
            title: 'Language',
            options: ['English'],
            selected: 'English',
            onSelected: (value) {
              setState(() => selectedLanguage = 'English');
              _persistSettings();
            },
          );
        },
      ),
      navigationTile(
        title: 'App appearance',
        icon: Icons.palette_outlined,
        value: selectedTheme,
        onTap: () {
          showSelection(
            title: 'App appearance',
            options: ['Light', 'Dark', 'System'],
            selected: selectedTheme,
            onSelected: (value) {
              setState(() => selectedTheme = value);
              AppPreferencesController.instance.setThemeMode(value);
              _persistSettings();
            },
          );
        },
        last: true,
      ),
    ]);
  }

  Widget privacySection() {
    return settingContainer([
      switchTile(
        title: 'Biometric lock',
        icon: Icons.fingerprint_rounded,
        subtitle: 'Protect your health records on launch & resume',
        value: biometricLock,
        onChanged: (value) async {
          if (value) {
            final available =
                await BiometricLockService.instance.isAvailable();
            if (!mounted) return;
            if (!available) {
              showMessage(
                'Biometric or device screen lock is not available on this device.',
              );
              return;
            }
            final verified = await BiometricLockService.instance.authenticate(
              reason: 'Confirm your identity to enable app lock',
            );
            if (!mounted) return;
            if (!verified) {
              showMessage('Biometric verification cancelled.');
              return;
            }
          }
          setState(() => biometricLock = value);
          await AppPreferencesController.instance.setBiometricLock(value);
          await _persistSettings();
          if (!mounted) return;
          showMessage(
            value
                ? 'Biometric app lock enabled.'
                : 'Biometric app lock turned off.',
          );
        },
      ),
      switchTile(
        title: 'Health tips',
        icon: Icons.favorite_outline_rounded,
        subtitle: 'Daily evening check-in reminder',
        value: healthTips,
        onChanged: (value) {
          setState(() => healthTips = value);
          _persistSettings(syncNotifications: true);
        },
      ),
      navigationTile(
        title: 'AI Food Scanner (Gemini)',
        icon: Icons.auto_awesome_outlined,
        value: FoodRecognitionService.activeModeLabel,
        onTap: _showGeminiKeyDialog,
      ),
      navigationTile(
        title: 'Export health data (JSON)',
        icon: Icons.download_outlined,
        onTap: _exportHealthData,
      ),
      navigationTile(
        title: 'Connected devices',
        icon: Icons.sensors_rounded,
        onTap: widget.onOpenConnectedDevices ??
                () => showMessage(
              'Phone sensors are available in the Sensors screen.',
            ),
        last: true,
      ),
    ]);
  }

  Future<void> _showGeminiKeyDialog() async {
    final controller = TextEditingController(
      text: AppPreferencesController.instance.geminiApiKey,
    );
    var obscure = true;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.card(dialogContext),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                'AI Food Scanner key',
                style: TextStyle(
                  color: AppColors.textPrimary(dialogContext),
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter a free Google AI Studio API key (aistudio.google.com/apikey — no credit card required) to enable live ${FoodRecognitionService.geminiModelLabel} meal recognition on this device.',
                    style: TextStyle(
                      color: AppColors.textMuted(dialogContext),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: 'Gemini API key',
                      hintText: 'AIza...',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () {
                          setDialogState(() => obscure = !obscure);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Demo security note: Saved locally on this device only (never uploaded to Firestore or hardcoded in the app). Use a backend proxy for commercial apps.',
                    style: TextStyle(
                      color: AppColors.textMuted(dialogContext),
                      fontSize: 10,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
              actions: [
                if (AppPreferencesController.instance.hasGeminiApiKey)
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, '__CLEAR__'),
                    child: Text(
                      'Clear',
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, controller.text.trim()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (result == null || !mounted) return;

    if (result == '__CLEAR__' || result.isEmpty) {
      await AppPreferencesController.instance.setGeminiApiKey('');
      if (!mounted) return;
      setState(() {});
      showMessage('Gemini API key cleared.');
      return;
    }

    await AppPreferencesController.instance.setGeminiApiKey(result);
    if (!mounted) return;
    setState(() {});
    showMessage('Gemini free-tier key saved locally for AI Food Scanner.');
  }

  Future<void> _exportHealthData() async {
    final repo = HealthRepository.instance;
    final payload = {
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'app': 'Health Tracker',
      'profile': {
        'fullName': repo.profile?.fullName,
        'email': repo.profile?.email,
        'age': repo.profile?.age,
        'heightCm': repo.profile?.heightCm,
        'weightKg': repo.latestWeightKg,
        'goals': repo.goals.toMap(),
      },
      'steps': repo.stepRecords
          .map((s) => {'dateKey': s.dateKey, 'steps': s.steps, 'notes': s.notes})
          .toList(),
      'workouts': repo.workouts
          .map(
            (w) => {
              'dateKey': w.dateKey,
              'title': w.title,
              'category': w.category,
              'durationMinutes': w.durationMinutes,
              'caloriesBurned': w.caloriesBurned,
              'notes': w.notes,
            },
          )
          .toList(),
      'foodEntries': repo.foodEntries
          .map(
            (f) => {
              'dateKey': f.dateKey,
              'name': f.name,
              'mealType': f.mealType,
              'servingSize': f.servingSize,
              'calories': f.calories,
              'proteinG': f.proteinG,
              'carbsG': f.carbsG,
              'fatG': f.fatG,
            },
          )
          .toList(),
      'waterEntries': repo.waterEntries
          .map((w) => {'dateKey': w.dateKey, 'amountMl': w.amountMl})
          .toList(),
      'sleepRecords': repo.sleepRecords
          .map(
            (s) => {
              'dateKey': s.dateKey,
              'durationHours': s.durationHours,
              'bedtime': '${s.bedtimeHour}:${s.bedtimeMinute.toString().padLeft(2, '0')}',
              'wake': '${s.wakeHour}:${s.wakeMinute.toString().padLeft(2, '0')}',
            },
          )
          .toList(),
      'vitals': repo.vitals
          .map(
            (v) => {
              'dateKey': v.dateKey,
              'type': v.type,
              'value': v.value,
              'secondaryValue': v.secondaryValue,
              'unit': v.unit,
            },
          )
          .toList(),
      'medicines': repo.medicines
          .map((m) => {'name': m.name, 'dosage': m.dosage, 'time': m.time})
          .toList(),
      'moodRecords': repo.moodRecords
          .map((m) => {'dateKey': m.dateKey, 'label': m.label, 'notes': m.notes})
          .toList(),
      'symptomRecords': repo.symptomRecords
          .map(
            (s) => {
              'dateKey': s.dateKey,
              'symptom': s.symptom,
              'severity': s.severity,
              'notes': s.notes,
            },
          )
          .toList(),
    };
    final jsonText = const JsonEncoder.withIndent('  ').convert(payload);
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!mounted) return;
    showMessage(
      'Health data exported to clipboard as JSON (${jsonText.length} characters).',
    );
  }

  Widget logoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: showLogoutDialog,
        icon: const Icon(
          Icons.logout_rounded,
          size: 19,
        ),
        label: const Text(
          'Log out',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: orange,
          backgroundColor: AppColors.dynamicCard,
          side: const BorderSide(
            color: Color(0xFFFFD9CB),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background(context, light: bg),
      child: SafeArea(
        top: false,
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 25),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  header(),
                  sectionTitle('Notifications & reminders'),
                  notificationsSection(),
                  sectionTitle('App preferences'),
                  preferencesSection(),
                  sectionTitle('Privacy & devices'),
                  privacySection(),
                  const SizedBox(height: 25),
                  logoutButton(),
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton.icon(
                      onPressed: _showDeleteAccountDialog,
                      icon: Icon(
                        Icons.delete_forever_outlined,
                        size: 18,
                        color: Colors.red.shade700,
                      ),
                      label: Text(
                        'Delete account',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Health Tracker  •  Version 1.0.0',
                      style: TextStyle(
                        color: grey,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
