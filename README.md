# FitLife – Healthy Lifestyle Flutter App

Complete Flutter frontend with Provider state management, wired to your Node.js backend.

## Screens

| Screen | Features |
|--------|----------|
| **Splash** | Animated logo, auto-login check |
| **Login** | Email/password, error handling, fade animation |
| **Register** | 3-step wizard: credentials → body stats → goal |
| **Home (Dashboard)** | Progress ring, calorie balance, stats grid, weekly bar chart, BMI card |
| **Calories** | Donut chart, macros (carbs/protein/fat), meals list with swipe-to-delete, barcode lookup |
| **Add Meal** | Barcode/manual entry, meal type selector, macros, Open Food Facts API |
| **Activity** | Steps banner, hourly chart, workouts list with swipe-to-delete, activity breakdown |
| **Add Workout** | 8 workout types, MET-based calorie auto-calc, duration slider |
| **Profile** | Weekly rings, body stats, daily goals progress, quick actions |
| **Progress** | Weight logging, chart with target line, stats (change, to-goal) |
| **Water & Sleep** | Tabbed, cup tracker with visual grid, sleep quality slider |
| **Notifications** | Unread count badge, mark-as-read |
| **Settings** | Profile edit, goal picker, activity level, daily targets, notification toggles, sign out |

## Setup

### 1. Install dependencies
```bash
cd fitness_app
flutter pub get
```

### 2. Set your server URL
Open `lib/services/api_service.dart` and change:
```dart
static const String baseUrl = 'http://10.0.2.2:5000/api';
```
- **Android emulator** → `http://10.0.2.2:5000/api`
- **iOS simulator** → `http://localhost:5000/api`
- **Physical device** → `http://<your-machine-ip>:5000/api`

### 3. Run
```bash
flutter run
```

## Architecture
```
lib/
├── main.dart                      # App + Provider + SplashGate + MainShell
├── theme/app_theme.dart           # Colors, theme
├── models/models.dart             # UserModel, MealModel, WorkoutModel, etc.
├── providers/app_provider.dart    # ChangeNotifier – all state & API calls
├── services/api_service.dart      # HTTP layer + barcode lookup
├── utils/app_utils.dart           # Date, BMI, MET calc, formatters
├── widgets/
│   ├── shared_widgets.dart        # StatCard, CircularProgress, ProgressBar
│   └── form_widgets.dart          # FieldLabel, AppTextField, PrimaryButton
└── screens/
    ├── login_screen.dart
    ├── register_screen.dart       # 3-step PageView
    ├── home_screen.dart
    ├── calories_screen.dart
    ├── add_meal_screen.dart       # Barcode + Open Food Facts
    ├── activity_screen.dart
    ├── add_workout_screen.dart    # MET auto-calc
    ├── profile_screen.dart
    ├── progress_screen.dart       # Weight chart
    ├── water_sleep_screen.dart    # Tabbed water + sleep
    ├── notifications_screen.dart
    └── settings_screen.dart       # Goal + activity picker
```

## Business Logic
| Feature | Where |
|---------|-------|
| BMR/TDEE calculation (Mifflin-St Jeor) | `UserModel.tdee`, `UserModel.dailyCalorieTarget` |
| MET-based calorie burn | `AppUtils.estimateBurn()` |
| BMI + category | `AppUtils.bmi()`, `AppUtils.bmiCategory()` |
| Open Food Facts barcode | `AddMealScreen._lookupBarcode()` |
| Token persistence | `ApiService.saveToken()` / `getToken()` |
| State management | `AppProvider` (Provider pattern) |

## Colors
| Token | Hex | Use |
|-------|-----|-----|
| primary | #2ECC8F | Steps, main green |
| caloriesColor | #E07B54 | Calories, running |
| activityColor | #9B8FE8 | Activity, purple |
| background | #F2F4F7 | App bg |
