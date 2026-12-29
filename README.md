# HEALTH TRACKER
### Intelligent Health, Nutrition, Fitness & Wellness Management System

**Health Tracker** is a comprehensive Flutter-based mobile application developed to provide an integrated solution for personal health monitoring, nutrition management, fitness tracking, and overall wellness management.

The application combines essential health monitoring tools, AI-assisted food recognition, physical activity tracking, hydration management, sleep monitoring, and health analytics within a centralized mobile platform.

Developed collaboratively by three Software Engineering students as part of the Mobile Application Development academic project, Health Tracker aims to make personal health management more accessible, organized, and convenient through modern mobile technologies and cloud-based services.

---

# 1. PROJECT INTRODUCTION

Maintaining personal health requires consistent monitoring of multiple factors, including vital signs, nutrition, physical activity, hydration, and sleep patterns. Managing these aspects through separate applications can make health tracking complicated and inconvenient.

Health Tracker addresses this challenge by integrating multiple health and wellness functionalities into one application.

The system provides users with the ability to:

- Record and monitor important health measurements.
- Analyze health trends and review progress.
- Scan food images and obtain AI-assisted nutritional information.
- Maintain daily food and calorie records.
- Track workouts, walking activities, and daily steps.
- Monitor water intake and personal wellness goals.
- Record sleep, mood, and symptoms.
- Manage personal health information through a secure account.

The application is structured around independent functional modules supported by shared data models, repositories, application services, and Firebase backend infrastructure.

# 2. PROJECT OBJECTIVES

The primary objectives of Health Tracker are:

1. To develop an integrated mobile platform for personal health and wellness management.
2. To simplify the recording and monitoring of vital health measurements.
3. To provide analytical insights into health trends and personal progress.
4. To incorporate AI-assisted food recognition for convenient nutrition tracking.
5. To encourage physical activity through workout and step-tracking functionality.
6. To support healthy hydration, sleep, and lifestyle habits.
7. To provide secure authentication and cloud-based data management.
8. To develop a modular and maintainable application architecture.

# 3. APPLICATION FEATURES

## 3.1 Authentication and User Management

The authentication module provides the foundation for secure user access and personalized application functionality.

**Implemented Features:**

- Splash Screen
- Welcome Screen
- User Registration
- Login and Authentication
- OTP Verification
- Health Onboarding
- Fitness Onboarding
- Nutrition Onboarding
- Personal Health Setup
- Profile Management
- Settings and Preferences
- Biometric Authentication Support
- Account Deletion and Logout

## 3.2 Core Application Management

The core application module provides centralized navigation and access to the application's main functionality.

**Implemented Features:**

- Main Navigation
- Home Dashboard
- Notifications
- Quick Add
- Connected Devices
- Emergency Health Card
- User Profile Integration

## 3.3 Health Monitoring and Vitals

The health monitoring module enables users to record and review important health measurements.

**Implemented Features:**

- Blood Pressure Tracking
- Blood Glucose Monitoring
- Blood Oxygen Monitoring
- Heart Rate Tracking
- Body Temperature Monitoring
- BMI Calculation
- Weight Tracking
- Vitals Dashboard

## 3.4 Health Analytics and Wellbeing

This module focuses on health progress, personal wellness, and historical health records.

**Implemented Features:**

- Health Analytics Dashboard
- Glucose Analytics
- Oxygen Analytics
- Temperature Analytics
- Weekly Health Reports
- Health Calendar
- Sleep Dashboard
- Sleep Analytics
- Sleep Recording
- Mood Tracking
- Symptom Tracking
- Medicine Management
- Streaks and Achievements
- Monthly Progress Monitoring

## 3.5 AI-Powered Nutrition Management

The nutrition module incorporates AI-assisted food image recognition and nutritional record management.

**Implemented Features:**

- Food Photo Scanner
- AI-Assisted Food Image Recognition
- Food Analysis Results
- Manual Food Entry
- Food Diary
- Calorie Dashboard
- Calorie Analytics
- Nutrition Analytics
- Nutrition Goals

Users can capture or select food images for AI-assisted analysis and use the available nutritional information to support food logging and calorie management.

## 3.6 Fitness and Physical Activity

The fitness module provides functionality for recording workouts and monitoring daily physical activity.

**Implemented Features:**

- Workout Dashboard
- Workout Library
- Active Workout Tracking
- Workout History
- Full Body Strength Workouts
- Morning Mobility Workouts
- Outdoor Walking
- Step Tracking
- Walking Analytics

## 3.7 Hydration and Personal Goals

This module supports daily hydration monitoring and personal wellness goals.

**Implemented Features:**

- Hydration Tracker
- Hydration History
- Water Intake Monitoring
- Personal Goals
- Track Hub

# 4. TECHNOLOGY STACK

The application uses modern mobile development technologies and backend services.

| Technology | Implementation Purpose |
|:--|:--|
| Flutter | Cross-platform mobile application development |
| Dart | Application programming language |
| Firebase Authentication | User authentication and account management |
| Cloud Firestore | Cloud-based application data storage |
| Firebase Storage | File and media storage |
| Firebase Cloud Functions | Server-side backend functionality |
| Gemini AI | AI-assisted food image recognition |
| Shared Preferences | Local application preferences |
| Flutter Local Notifications | Local notification management |
| Health Connect | Health data integration |
| Pedometer | Step tracking |
| Geolocator | Location-based functionality |
| Git and GitHub | Version control and collaborative development |

# 5. SYSTEM ARCHITECTURE

Health Tracker uses a modular application structure that separates the presentation layer, data management, business logic, and backend infrastructure.

### 5.1 Presentation Layer

Responsible for application screens, user interaction, navigation, and displaying health information.

### 5.2 Data and Model Layer

Contains structured data models for users, health records, nutrition, fitness, hydration, and other application information.

### 5.3 Repository Layer

Provides an organized interface for accessing and managing application data.

### 5.4 Service Layer

Contains application logic for authentication, Firebase communication, nutrition analysis, fitness tracking, notifications, vitals, and wellbeing.

### 5.5 Backend Layer

Uses Firebase services to support authentication, cloud data storage, security rules, and server-side functionality.

### Project Directory Structure

```text
health-tracker-flutter-app/
│
├── android/
├── ios/
├── linux/
├── macos/
├── web/
├── windows/
│
├── assets/
│   └── images/
│
├── functions/
│   ├── index.js
│   ├── otp.js
│   ├── package.json
│   └── test/
│
├── lib/
│   ├── models/
│   ├── repositories/
│   ├── screens/
│   ├── services/
│   ├── utils/
│   ├── widgets/
│   └── main.dart
│
├── test/
│
├── firebase.json
├── firestore.rules
├── firestore.indexes.json
├── storage.rules
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

# 6. FIREBASE BACKEND AND DATA MANAGEMENT

Firebase provides the cloud infrastructure for authentication and application data management.

**Backend Components:**

- Firebase Authentication
- Cloud Firestore Database
- Firebase Application Configuration
- User Profile Repository
- Health Records Repository
- Firestore Security Rules
- Firebase Storage Security Rules
- Cloud Functions
- User Management Services
- Account Deletion Services

The repository-based structure separates data access responsibilities from the presentation layer, supporting maintainability and organized application development.

# 7. INSTALLATION AND CONFIGURATION

Follow the instructions below to set up the application development environment.

## 7.1 Prerequisites

Install the following tools:

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- Git
- Firebase project access

## 7.2 Clone the Repository

```bash
git clone https://github.com/Huzaira-Rehman/health-tracker-flutter-app.git
```

## 7.3 Navigate to the Project Directory

```bash
cd health-tracker-flutter-app
```

## 7.4 Install Dependencies

```bash
flutter pub get
```

## 7.5 Configure Firebase

Configure the application using the appropriate Firebase project configuration files:

- `lib/firebase_options.dart`
- `android/app/google-services.json`

Ensure that the required Firebase services, authentication methods, and database permissions are configured.

## 7.6 Configure AI Services

Set up the required Gemini API credentials using secure configuration methods.

Do not expose private API keys, service account credentials, or other sensitive information in source code or public repositories.

## 7.7 Run the Application

Connect an Android device or start an emulator.

```bash
flutter run
```

# 8. TEAM MEMBERS AND DEVELOPMENT CONTRIBUTIONS

The Health Tracker application was developed through collaborative implementation, with each team member responsible for dedicated modules and specific technical responsibilities.

## 8.1 Huzaira Rehman

**Authentication, User Management & Firebase Backend Engineering**

**Development Scope:**

- Authentication and User Management
- Splash and Welcome Screens
- Login and User Registration
- OTP Verification
- Health, Fitness and Nutrition Onboarding
- Personal Health Setup
- User Profile and Settings
- Main Navigation and Home Dashboard
- Notifications and Quick Add
- Connected Devices
- Emergency Health Card Data Management

**Backend Engineering:**

- Firebase Authentication Integration
- Firebase Project Configuration
- Cloud Firestore Integration
- User Profile Data Models
- Health Records Data Models
- User Profile Repository
- Health Records Repository
- Firestore Security Rules
- Firebase Storage Security Rules
- Cloud Functions Implementation
- Authentication and User Services
- Account Deletion and Logout Functionality
- Data Management and Synchronization

**Integration Responsibilities:**

- Integration of application modules
- Coordination of shared application components
- Backend and frontend integration
- Final project integration and delivery preparation

## 8.2 Maryam Zahid

**Health Monitoring, Vitals Analytics & Wellbeing Engineering**

**Vitals Development:**

- Vitals Dashboard
- Blood Pressure Monitoring
- Blood Glucose Tracking
- Blood Oxygen Monitoring
- Heart Rate Tracking
- Body Temperature Monitoring
- BMI Calculation and Tracking
- Weight Tracking

**Health Analytics:**

- Health Analytics Dashboard
- Glucose Analytics
- Oxygen Analytics
- Temperature Analytics
- Weekly Health Reports
- Health Calendar
- Monthly Progress Monitoring

**Wellbeing Development:**

- Sleep Dashboard
- Sleep Analytics
- Sleep Recording
- Mood Tracking
- Symptom Tracking
- Medicine Management
- Streaks and Achievements
- Health Progress Monitoring

**Shared Development Responsibilities:**

- Vitals data models and validation
- Health measurement calculations
- Vitals service implementation
- Sleep and wellbeing logic
- Emergency Health Card interface collaboration

## 8.3 Manahil Eman

**AI Nutrition, Fitness & Activity Tracking Engineering**

**AI Nutrition Development:**

- Food Photo Scanner
- AI-Assisted Food Image Recognition
- Food Analysis Results
- Manual Food Entry
- Food Diary
- Calorie Dashboard
- Calorie Analytics
- Nutrition Analytics
- Nutrition Goals

**Fitness and Activity Development:**

- Workout Dashboard
- Workout Library
- Active Workout Tracking
- Workout History
- Full Body Strength Workouts
- Morning Mobility Workouts
- Outdoor Walking
- Step Tracking
- Walking Analytics

**Hydration and Goals Development:**

- Hydration Tracker
- Hydration History
- Goals Screen
- Track Hub

**Shared Development Responsibilities:**

- Gemini food image recognition integration
- Nutrition calculations
- Food history management
- Step tracking implementation
- Workout tracking logic
- Fitness and hydration service integration

---

# 9. DEVELOPMENT WORKFLOW

The project follows a collaborative Git-based development workflow.

- Each team member works on assigned application modules.
- Development work is organized through dedicated Git branches.
- Changes are committed and pushed to GitHub.
- Pull Requests are used to integrate individual contributions.
- The `main` branch contains the integrated project.
- Shared components are coordinated across team modules.

### Main Development Branch

```text
main
```

### Feature Branches

```text
feature/huzaira-core-backend
feature/maryam-vitals-wellbeing
feature/manahil-nutrition-fitness
```

# 10. SECURITY AND PRIVACY

The application incorporates Firebase-based security mechanisms to support responsible management of user accounts and personal health information.

Security considerations include:

- Firebase Authentication for user identity management.
- Firestore Security Rules for database access control.
- Firebase Storage Security Rules for file access.
- Secure configuration of third-party API credentials.
- Controlled access to personal health records.
- Responsible handling of user information.

Personal health information should be handled securely. Application-generated health information and AI-assisted nutritional estimates are not substitutes for professional medical advice.

# 11. FUTURE DEVELOPMENT

Potential future improvements include:

- Expanded wearable device integration.
- Advanced personalized health analytics.
- Improved AI nutrition recommendations.
- Enhanced fitness and workout planning.
- Additional health report formats.
- Expanded accessibility and localization.
- Additional automated testing.
- Improved data visualization and reporting.

# 12. PROJECT INFORMATION

| Project Attribute | Details |
|:--|:--|
| Project Name | Health Tracker |
| Application Type | Mobile Health and Wellness Application |
| Development Framework | Flutter |
| Programming Language | Dart |
| Backend Infrastructure | Firebase |
| AI Integration | Gemini AI |
| Primary Platform | Android |
| Version Control | Git and GitHub |
| Default Branch | main |
| Development Model | Collaborative Team Development |
| Academic Subject | Mobile Application Development |

# 13. DISCLAIMER

Health Tracker is an academic software development project designed to support personal health awareness, nutrition tracking, fitness monitoring, and wellness management.

The application is not intended to diagnose, treat, cure, or prevent any medical condition. It does not replace professional medical consultation, diagnosis, or healthcare services.

Users should consult qualified healthcare professionals when making medical decisions.

---

# PROJECT CONTRIBUTORS

**Huzaira Rehman**  
Authentication, User Management & Firebase Backend Engineering

**Maryam Zahid**  
Health Monitoring, Vitals Analytics & Wellbeing Engineering

**Manahil Eman**  
AI Nutrition, Fitness & Activity Tracking Engineering

---

**HEALTH TRACKER**

*An Integrated Approach to Personal Health, Fitness and Wellness Management.*
