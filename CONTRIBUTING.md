# Contributing Guide — Health Tracker (3-Member Workflow)

Repository: `https://github.com/Huzaira-Rehman/health-tracker`  
Firebase Project: `health-tracker-aaa5f` (Spark free plan)

## Branch Strategy

```text
main
├── feature/huzaira-core-backend
├── feature/maryam-vitals-wellbeing
└── feature/manahil-nutrition-fitness
```

- **`main`**: Protected integration branch. All changes enter `main` through reviewed **Pull Requests (PRs)**. Do **not** push directly to `main` or force-push.
- Each contributor works on their own branch using **their own GitHub account** and their own Git credentials (GitHub CLI / Credential Manager / SSH key).
- **Never** share passwords, personal access tokens (PATs), Gemini API keys, service-account JSONs, or keystores.
- **Never** commit commits under another teammate's name or email.

---

## Module Ownership

### 1. Huzaira — Authentication, Firebase, User Management, Core Application, Backend & Final Integration
**Branch:** `feature/huzaira-core-backend`

- **App Entry & Navigation:**
  - `lib/main.dart`, `lib/firebase_options.dart`
  - `lib/screens/splash_screen.dart`, `lib/screens/welcome_screen.dart`, `lib/screens/main_navigation_screen.dart`
  - `lib/screens/home_dashboard_screen.dart`, `lib/screens/track_hub_screen.dart`, `lib/screens/quick_add_screen.dart`
  - `lib/widgets/health_bottom_nav.dart`, `lib/widgets/email_typo_banner.dart`
- **Auth, Profile, Settings & Notifications:**
  - `lib/screens/login_screen.dart`, `lib/screens/create_account_screen.dart`, `lib/screens/otp_verification_screen.dart`
  - `lib/screens/health_onboarding_screen.dart`, `lib/screens/personal_health_setup_screen.dart`
  - `lib/screens/profile_screen.dart`, `lib/screens/settings_screen.dart`, `lib/screens/goals_screen.dart`, `lib/screens/notifications_screen.dart`
- **Core Repositories, Services & Backend:**
  - `lib/repositories/auth_repository.dart`, `lib/repositories/health_repository.dart`, `lib/repositories/app_preferences_controller.dart`
  - `lib/models/user_profile_model.dart`, `lib/models/health_records.dart`
  - `lib/services/firebase_bootstrap.dart`, `lib/services/auth_service.dart`, `lib/services/user_service.dart`, `lib/services/account_deletion_service.dart`, `lib/services/biometric_lock_service.dart`, `lib/services/email_otp_service.dart`, `lib/services/local_notification_service.dart`
  - `lib/utils/app_actions.dart`, `lib/utils/app_themes.dart`, `lib/utils/date_utils.dart`, `lib/utils/error_messages.dart`, `lib/utils/unit_converter.dart`, `lib/utils/validators.dart`
  - `firestore.rules`, `firestore.indexes.json`, `storage.rules`, `firebase.json`, `functions/`
  - `pubspec.yaml`, `pubspec.lock`, `test/`

### 2. Maryam — Vitals, Health Analytics & Wellbeing
**Branch:** `feature/maryam-vitals-wellbeing`

- **Vitals & Measurements:**
  - `lib/screens/vitals_dashboard_screen.dart`, `lib/screens/heart_rate_tracker_screen.dart`
  - `lib/screens/blood_pressure_screen.dart`, `lib/screens/blood_glucose_screen.dart`, `lib/screens/glucose_analytics_screen.dart`
  - `lib/screens/blood_oxygen_screen.dart`, `lib/screens/oxygen_analytics_screen.dart`
  - `lib/screens/body_temperature_screen.dart`, `lib/screens/temperature_analytics_screen.dart`
  - `lib/screens/weight_tracker_screen.dart`, `lib/screens/bmi_tracker_screen.dart`
  - `lib/models/glucose_data.dart`, `lib/services/vitals_service.dart`
- **Wellbeing, Medicine & Emergency:**
  - `lib/screens/medicine_dashboard_screen.dart`, `lib/screens/add_medicine_screen.dart`, `lib/screens/edit_medicine_screen.dart`
  - `lib/models/medicine_data.dart`, `lib/services/medicine_service.dart`
  - `lib/screens/mood_tracker_screen.dart`, `lib/screens/symptom_tracker_screen.dart`
  - `lib/screens/emergency_health_card_screen.dart`, `lib/screens/connected_devices_screen.dart`
  - `lib/services/wellbeing_service.dart`
- **Analytics, Reports & Sleep:**
  - `lib/screens/health_analytics_screen.dart`, `lib/screens/weekly_health_report_screen.dart`, `lib/screens/monthly_progress_screen.dart`
  - `lib/screens/health_calendar_screen.dart`, `lib/screens/streaks_achievements_screen.dart`
  - `lib/screens/sleep_dashboard_screen.dart`, `lib/screens/sleep_analytics_screen.dart`, `lib/screens/record_sleep_sheet.dart`
  - `lib/utils/health_calculations.dart`

### 3. Manahil — AI Nutrition, Food Recognition, Fitness, Activity & Hydration
**Branch:** `feature/manahil-nutrition-fitness`

- **AI Nutrition & Food Diary:**
  - `lib/screens/nutrition_onboarding_screen.dart`, `lib/screens/calorie_dashboard_screen.dart`, `lib/screens/calorie_analytics_screen.dart`
  - `lib/screens/food_diary_screen.dart`, `lib/screens/add_food_manually_screen.dart`, `lib/screens/food_photo_scanner_screen.dart`, `lib/screens/food_analysis_result_screen.dart`, `lib/screens/nutrition_analytics_screen.dart`
  - `lib/services/food_recognition_service.dart`, `lib/services/nutrition_service.dart`
- **Fitness, Workouts & Activity:**
  - `lib/screens/fitness_onboarding_screen.dart`, `lib/screens/workout_dashboard_screen.dart`, `lib/screens/workout_library_screen.dart`
  - `lib/screens/active_workout_screen.dart`, `lib/screens/workout_history_screen.dart`
  - `lib/screens/full_body_strength_detail_screen.dart`, `lib/screens/morning_mobility_detail_screen.dart`, `lib/screens/outdoor_walking_detail_screen.dart`
  - `lib/screens/step_tracker_screen.dart`, `lib/screens/walking_analytics_screen.dart`
  - `lib/models/step_data.dart`, `lib/services/fitness_service.dart`, `lib/services/phone_step_sensor_service.dart`, `lib/services/gps_tracking_service.dart`, `lib/services/health_connect_service.dart`
- **Hydration:**
  - `lib/screens/hydration_tracker_screen.dart`, `lib/screens/hydration_history_screen.dart`
  - `lib/models/water_data.dart`, `lib/services/hydration_sleep_service.dart`

---

## Setup Instructions for All Three Members

1. **Accept the GitHub collaborator invite** sent by the repo owner (`Huzaira-Rehman`) to **your own GitHub account**.
2. **Configure your own Git identity** (use your own name and GitHub email):
   ```bash
   git config --global user.name "Your Full Name"
   git config --global user.email "your-github-email@example.com"
   ```
3. **Clone the repository** and install dependencies (never commit secrets or local configs):
   ```bash
   git clone https://github.com/Huzaira-Rehman/health-tracker.git
   cd health-tracker
   flutter pub get
   ```
4. **Before opening any Pull Request, run:**
   ```bash
   flutter analyze --no-pub
   flutter test
   ```
   Confirm `flutter test` passes completely and you introduced zero new errors or warnings.

---

## Per-Member Workflow

### Huzaira (`feature/huzaira-core-backend`)
```bash
git checkout feature/huzaira-core-backend
# Review your changes carefully:
git status
# Stage only intended files (no build/, .dart_tool/, secrets, or APKs):
git add <files>
git commit -m "feat(core): <short description>"
git push -u origin feature/huzaira-core-backend
```
Then open a Pull Request on GitHub: `feature/huzaira-core-backend` → `main`. Review and merge before Maryam and Manahil branch/rebase their latest changes.

### Maryam (`feature/maryam-vitals-wellbeing`)
```bash
git fetch origin
git checkout -b feature/maryam-vitals-wellbeing origin/main
# (If the branch already exists: git checkout feature/maryam-vitals-wellbeing && git merge origin/main)
# Make edits inside Maryam's owned modules only.
flutter analyze --no-pub
flutter test
git add <your-modified-files>
git commit -m "feat(vitals-wellbeing): <short description>"
git push -u origin feature/maryam-vitals-wellbeing
```
Open a Pull Request on GitHub from your own account: `feature/maryam-vitals-wellbeing` → `main`. Request review from a teammate before merging.

### Manahil (`feature/manahil-nutrition-fitness`)
```bash
git fetch origin
git checkout -b feature/manahil-nutrition-fitness origin/main
# (If the branch already exists: git checkout feature/manahil-nutrition-fitness && git merge origin/main)
# Make edits inside Manahil's owned modules only.
flutter analyze --no-pub
flutter test
git add <your-modified-files>
git commit -m "feat(nutrition-fitness): <short description>"
git push -u origin feature/manahil-nutrition-fitness
```
Open a Pull Request on GitHub from your own account: `feature/manahil-nutrition-fitness` → `main`. Request review from a teammate before merging.

---

## Rules for Shared Files & Secrets
- If Maryam or Manahil needs a change in shared files (`pubspec.yaml`, `lib/main.dart`, `lib/repositories/health_repository.dart`, `lib/screens/main_navigation_screen.dart`, or `firestore.rules`), coordinate with Huzaira first or note it clearly in your PR description to avoid merge conflicts.
- **Gemini API key:** Enter it locally inside the app (**Settings → AI Food Scanner**) on your test phone. Never put it in Dart source files, `.env` files tracked by Git, or PR descriptions.
- **Before merging any PR:** Check the **Files changed** tab on GitHub to confirm no secrets, keystores (`*.jks`/`*.keystore`), APKs, `build/`, `.dart_tool/`, or `functions/node_modules/` are included.
