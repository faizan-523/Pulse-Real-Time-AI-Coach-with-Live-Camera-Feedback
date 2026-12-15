# Pulse – AI-Powered Personalized Sports & Fitness Trainer

Pulse is a Flutter-based mobile application designed to help users improve their fitness and sports performance through personalized workout recommendations, AI-powered exercise tracking, and progress monitoring.

The application uses Google ML Kit Pose Detection to analyze body movements through the mobile camera and provides exercise feedback using custom movement-analysis logic.

## Features

### 1. User Authentication
- User registration and login.
- Firebase Authentication integration.
- Persistent login sessions.
- Secure user-specific data access.

### 2. Personalized Onboarding
- Select preferred sports.
- Choose fitness level.
- Select fitness goals.
- Specify training experience.
- Set daily training time.

### 3. Personalized Workout Recommendations
- Recommends workouts based on user preferences.
- Considers selected sports, fitness goals, fitness level, and available training time.
- Uses a weighted rule-based scoring algorithm.
- Displays the top three recommended workouts.

### 4. AI Camera Coach
- Uses the mobile camera for real-time pose detection.
- Integrates Google's pretrained ML Kit Pose Detection model.
- Detects human body landmarks.
- Calculates joint angles using custom Dart logic.
- Tracks exercise repetitions.
- Provides exercise form feedback.
- Displays a visual skeleton overlay.

### 5. Supported Exercises
- Bodyweight Squat
- Push-Up
- Walking Lunges
- Plank Hold
- Shoulder Press
- Bicep Curl

### 6. Workout Management
- Browse workout categories.
- Search for exercises.
- Start workout sessions.
- View workout summaries.
- Maintain workout history.

### 7. Progress Tracking
- Monitor workout activity.
- Review previous workout sessions.
- View fitness progress.

### 8. Sport-Specific Drills
- Explore drills designed for different sports.
- Access additional training activities.

### 9. Notifications and Reminders
- Enable or disable workout notifications.
- Configure daily workout reminders.
- Receive local notifications.

### 10. Profile Management
- View personal fitness information.
- Edit profile details.
- Update fitness goals and preferences.

## Technologies Used

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Application programming language |
| Firebase Authentication | User registration and login |
| Cloud Firestore | Cloud database |
| Google ML Kit Pose Detection | Human body pose detection |
| Camera Package | Mobile camera access |
| SharedPreferences | Local notification preferences |
| Flutter Local Notifications | Workout reminders |
| Flutter TTS | Voice coaching |
| Google Fonts | Typography |

## AI and Machine Learning Integration

Pulse integrates Google's pretrained **ML Kit Pose Detection Base Model**.

The model detects body landmarks from camera frames. These landmarks provide the coordinates of important body parts, such as shoulders, elbows, wrists, hips, knees, and ankles.

The application then uses custom Dart logic to:

1. Process detected body landmarks.
2. Calculate joint angles.
3. Identify exercise movement phases.
4. Track exercise repetitions.
5. Evaluate exercise movement and provide feedback.

**Important:** The application uses a pretrained Google ML Kit model. The model was not trained from scratch as part of this project. Exercise repetition counting and movement analysis are implemented using custom rule-based Dart logic.

## Workout Recommendation Algorithm

Pulse uses a weighted rule-based scoring algorithm to personalize workout recommendations.

| Recommendation Criteria | Weight |
|---|---:|
| Sport Match | +4 |
| Fitness Goal Match | +4 |
| Fitness Level Match | +2 |
| Training Duration Match | +2 |
| Beginner Suitability | +1 |

Each workout receives a score based on the user's fitness profile. The application then selects the three highest-scoring workouts.

This is a rule-based recommendation system, not a separately trained machine learning model.

## Backend and Database

Pulse uses Firebase as its backend service.

### Firebase Authentication
- Handles user registration and login.
- Manages authenticated user sessions.

### Cloud Firestore
Stores application data in a NoSQL document-based database.

Main data collections include:

- `users` – User profiles, sports preferences, fitness goals, and onboarding information.
- `workout_history` – Completed workout records.

Daily workout plan information is also persisted using Firestore.

### SharedPreferences
Used for storing small local notification settings, such as notification preferences and reminder time.

## Application Architecture

Pulse follows a modular Flutter application structure.

- **Presentation Layer:** Flutter screens and user interface.
- **Application Logic:** Dart-based business logic and workout recommendations.
- **Backend Services:** Firebase Authentication and Cloud Firestore.
- **AI Integration:** Google ML Kit Pose Detection.
- **Local Services:** SharedPreferences and local notifications.

The application integrates Firebase SDKs and Google ML Kit directly through Flutter packages. It does not use a separately developed Node.js, Express.js, or PHP REST API backend.

## Project Structure

```text
pulse/
│
├── android/
│
├── assets/
│
├── lib/
│   ├── features/
│   │   ├── ai_coach/
│   │   ├── auth/
│   │   ├── home/
│   │   ├── onboarding/
│   │   ├── profile/
│   │   ├── progress/
│   │   ├── workouts/
│   │   └── sport_drills/
│   │
│   ├── firebase_options.dart
│   └── main.dart
│
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

*Note: This is a simplified representation of the project structure.*

## Installation and Setup

### Prerequisites

Make sure the following tools are installed:

- Flutter SDK
- Dart SDK
- Android Studio or Visual Studio Code
- Android device or emulator
- Firebase project

### Step 1: Clone the Repository

```bash
git clone YOUR_GITHUB_REPOSITORY_URL
```

### Step 2: Open the Project

```bash
cd pulse
```

### Step 3: Install Dependencies

```bash
flutter pub get
```

### Step 4: Configure Firebase

Connect the Flutter application to your Firebase project using FlutterFire configuration.

Make sure Firebase Authentication and Cloud Firestore are enabled.

### Step 5: Run the Application

Connect an Android device with USB debugging enabled and execute:

```bash
flutter run
```

## Permissions

The application requires relevant Android permissions for its functionality:

- Camera access for AI-based pose detection.
- Internet access for Firebase services.
- Notification permissions where required by the Android version.

## Security

- Firebase Authentication manages user identity.
- Firestore security rules restrict access to authenticated users' own data.
- User-specific documents are associated with Firebase Authentication UIDs.

## Future Enhancements

- Train a custom exercise recognition model.
- Improve exercise form analysis and scoring.
- Add more sports and exercise categories.
- Introduce advanced fitness analytics.
- Improve personalized training recommendations.
- Expand AI-based coaching capabilities.

## Project Information

**Project Name:** Pulse – AI-Powered Personalized Sports & Fitness Trainer

**Platform:** Android Mobile Application

**Framework:** Flutter

**Programming Language:** Dart

**Backend:** Firebase

**Database:** Cloud Firestore

**AI Model:** Google ML Kit Pose Detection (Base Model)

**Project Type:** Mobile Application Development Project

## Developer

Developed as an academic Mobile Application Development project.

