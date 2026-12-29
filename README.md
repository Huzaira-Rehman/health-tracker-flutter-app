# HEALTH TRACKER

### An Integrated Health, Nutrition, Fitness & Wellness Management Application

**Health Tracker** is a comprehensive Flutter-based mobile application developed to simplify personal health management through an integrated digital platform.

The application combines health monitoring, AI-assisted nutrition analysis, fitness tracking, hydration management, sleep monitoring, and health analytics to help users maintain a healthier lifestyle.

Developed collaboratively by three Software Engineering students as part of the Mobile Application Development project.

---

## PROJECT OVERVIEW

Maintaining a healthy lifestyle involves monitoring different aspects of personal wellbeing, including vital signs, nutrition, physical activity, hydration, and sleep.

Health Tracker brings these essential functionalities together in one application, allowing users to record health information, monitor daily activities, analyze progress, and manage personal wellness goals.

The application uses Flutter for mobile development and Firebase for backend infrastructure, with AI-assisted food recognition to support nutrition tracking.

## KEY FEATURES

### 1. Authentication & User Management

- Splash Screen and Welcome Screen
- User Registration and Login
- OTP Verification
- Health Onboarding
- Fitness and Nutrition Onboarding
- Personal Health Setup
- User Profile Management
- Settings and Preferences
- Biometric Authentication
- Account Management and Deletion

### 2. Health Monitoring & Vitals

- Blood Pressure Monitoring
- Blood Glucose Tracking
- Blood Oxygen Monitoring
- Heart Rate Tracking
- Body Temperature Monitoring
- BMI Calculation
- Weight Tracking
- Centralized Vitals Dashboard

### 3. Health Analytics & Wellbeing

- Health Analytics Dashboard
- Glucose Analytics
- Oxygen Analytics
- Temperature Analytics
- Weekly Health Reports
- Health Calendar
- Sleep Dashboard and Analytics
- Mood Tracking
- Symptom Tracking
- Medicine Management
- Streaks and Achievements
- Monthly Progress Monitoring

### 4. AI-Powered Nutrition

- Food Photo Scanner
- AI-Assisted Food Image Recognition
- Food Analysis Results
- Manual Food Entry
- Food Diary
- Calorie Dashboard
- Calorie Analytics
- Nutrition Analytics
- Nutrition Goals

### 5. Fitness & Physical Activity

- Workout Dashboard
- Workout Library
- Active Workout Tracking
- Workout History
- Full Body Strength Workouts
- Morning Mobility Exercises
- Outdoor Walking
- Step Tracking
- Walking Analytics

### 6. Hydration & Personal Goals

- Daily Water Intake Tracking
- Hydration History
- Personal Goal Management
- Track Hub

### 7. Core Application

- Home Dashboard
- Main Navigation
- Notifications
- Quick Add
- Connected Devices
- Emergency Health Card

---

## TECHNOLOGY STACK

| Technology | Purpose |
|:--|:--|
| Flutter | Cross-platform mobile development |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Cloud database |
| Firebase Storage | File and media storage |
| Firebase Cloud Functions | Backend functionality |
| Gemini AI | AI-assisted food recognition |
| Shared Preferences | Local preference management |
| Health Connect | Health data integration |
| Pedometer | Step tracking |
| Geolocator | Location-based functionality |

---

## APPLICATION ARCHITECTURE

The application follows a modular structure that separates user interface components, business logic, data models, repositories, and backend services.

```text
HEALTH TRACKER
│
├── lib/
│   │
│   ├── models/
│   ├── repositories/
│   ├── screens/
│   ├── services/
│   ├── utils/
│   ├── widgets/
│   │
│   └── main.dart
│
├── functions/
│   ├── index.js
│   ├── otp.js
│   └── test/
│
├── android/
├── ios/
├── web/
├── windows/
├── linux/
├── macos/
│
├── firebase.json
├── firestore.rules
├── firestore.indexes.json
├── storage.rules
├── pubspec.yaml
├── pubspec.lock
│
└── README.md
```

---

## FIREBASE BACKEND INTEGRATION

Firebase provides the backend infrastructure for authentication, cloud data storage, and application services.

### Backend Components

- Firebase Authentication
- Cloud Firestore Database
- User Profile Repository
- Health Records Repository
- Firebase Application Configuration
- Firestore Security Rules
- Firebase Storage Security Rules
- Cloud Functions
- Account Deletion Services
- User Data Management

---

## INSTALLATION & SETUP

Follow these steps to configure and run the application locally.

### Prerequisites

Make sure the following tools are installed:

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- Git
- Firebase Project Access

### Step 1: Clone the Repository

```bash
git clone https://github.com/Huzaira-Rehman/health-tracker-flutter-app.git
```

### Step 2: Navigate to the Project Directory

```bash
cd health-tracker-flutter-app
```

### Step 3: Install Dependencies

```bash
flutter pub get
```

### Step 4: Configure Firebase

Configure the application using the appropriate Firebase project configuration files:

- `lib/firebase_options.dart`
- `android/app/google-services.json`

Ensure that the required Firebase services are enabled.

### Step 5: Configure AI Services

Configure the required Gemini API credentials using secure configuration methods.

**Important:** Never expose private API keys, service account credentials, or other sensitive information in public repositories.

### Step 6: Run the Application

Connect an Android device or launch an emulator.

```bash
flutter run
```

---

## TEAM MEMBERS & CONTRIBUTIONS

This project was developed through collaborative work, with each team member responsible for specific application modules.

### Huzaira Rehman

**Role: Core Application & Backend Development**

Responsibilities:

- Authentication and User Management
- Registration and Login
- OTP Verification
- Health, Fitness and Nutrition Onboarding
- Personal Health Setup
- Profile and Settings
- Main Navigation and Home Dashboard
- Notifications and Quick Add
- Connected Devices
- Emergency Health Card Data
- Firebase Authentication and Configuration
- Firestore Repositories and Data Models
- Cloud Functions and Security Rules
- Account Deletion and Backend Services
- Final Application Integration

### Maryam Zahid

**Role: Vitals, Health Analytics & Wellbeing**

Responsibilities:

- Vitals Dashboard
- Blood Pressure Monitoring
- Blood Glucose Tracking
- Blood Oxygen Monitoring
- Heart Rate Tracking
- Body Temperature
- BMI and Weight Tracking
- Health Analytics
- Glucose, Oxygen and Temperature Analytics
- Weekly Health Reports
- Health Calendar
- Sleep Dashboard and Analytics
- Mood and Symptom Tracking
- Medicine Management
- Streaks and Achievements
- Monthly Progress

### Manahil Eman

**Role: AI Nutrition, Fitness & Hydration**

Responsibilities:

- Food Photo Scanner
- AI-Assisted Food Recognition
- Food Analysis Results
- Manual Food Entry
- Food Diary
- Calorie Dashboard and Analytics
- Nutrition Analytics and Goals
- Workout Dashboard and Library
- Active Workout and Workout History
- Strength and Mobility Workouts
- Outdoor Walking
- Step Tracking
- Walking Analytics
- Hydration Tracker and History
- Goals and Track Hub

---

## SECURITY & PRIVACY

The application incorporates security practices through Firebase services and backend access controls.

- Firebase Authentication for user identity management.
- Firestore Security Rules for database access control.
- Firebase Storage Security Rules for file access.
- Secure handling of third-party API credentials.
- Controlled access to personal health information.

Personal health information should be handled responsibly. AI-generated nutritional estimates and application health records are not substitutes for professional medical advice.

---

## FUTURE ENHANCEMENTS

Potential improvements for future versions include:

- Expanded wearable device integration
- More advanced health analytics
- Personalized AI nutrition recommendations
- Enhanced fitness planning
- Additional health report formats
- Improved accessibility and localization
- Expanded automated testing

---

## PROJECT INFORMATION

| Project Detail | Description |
|:--|:--|
| Project Name | Health Tracker |
| Application Type | Mobile Application |
| Development Framework | Flutter |
| Programming Language | Dart |
| Backend Platform | Firebase |
| AI Integration | Gemini AI |
| Repository | GitHub |
| Default Branch | main |
| Project Type | Academic Team Project |

---

## GITHUB REPOSITORY

**Repository:** [Health Tracker – GitHub](https://github.com/Huzaira-Rehman/health-tracker-flutter-app)

**Default Branch:** `main`

---

## DISCLAIMER

Health Tracker is an academic software development project designed to support personal health awareness, nutrition tracking, fitness monitoring, and wellness management.

The application is not intended to diagnose, treat, cure, or prevent medical conditions. It does not replace professional medical consultation or healthcare services.

---

## ACKNOWLEDGEMENTS

Developed collaboratively by:

- Huzaira Rehman
- Maryam Zahid
- Manahil Eman

---

<p align="center">

**HEALTH TRACKER**

*Your Health. Your Progress. Your Wellness.*

</p>
