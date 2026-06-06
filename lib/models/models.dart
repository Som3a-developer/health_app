// ─────────────────────────────────────────────────────────────────────────────
// MODELS  –  keys mapped to EXACT backend response field names
// Backend: Node.js + MySQL, MVC structure
// ─────────────────────────────────────────────────────────────────────────────

// ── Helpers ───────────────────────────────────────────────────────────────────

/// Safely parse a number from a JSON value (int, double, or string).
double _d(dynamic v, [double fallback = 0]) {
  if (v == null) return fallback;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

int _i(dynamic v, [int fallback = 0]) {
  if (v == null) return fallback;
  if (v is int) return v;
  if (v is double) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

String _s(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  return v.toString();
}

// ── User ─────────────────────────────────────────────────────────────────────
class UserModel {
  final int?    id;
  final String  name;
  final String  email;
  final double? weight;
  final double? height;
  final String? activityLevel;
  final String? goal;
  final double? targetWeight;
  final int?    age;
  final String? gender;
  final double? bmi;
  final int     dayStreak;
  final int     goalsAchieved;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    this.weight,
    this.height,
    this.activityLevel,
    this.goal,
    this.targetWeight,
    this.age,
    this.gender,
    this.bmi,
    this.dayStreak    = 0,
    this.goalsAchieved = 0,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
    // backend returns UserID or id
    id:             _i(j['UserID'] ?? j['userID'] ?? j['id']),
    name:           _s(j['Name'] ?? j['name']),
    email:          _s(j['Email'] ?? j['email']),
    weight:         j['Weight'] != null ? _d(j['Weight'])
                  : j['weight'] != null ? _d(j['weight']) : null,
    height:         j['Height'] != null ? _d(j['Height'])
                  : j['height'] != null ? _d(j['height']) : null,
    activityLevel:  _s(j['ActivityLevel'] ?? j['activityLevel'], ''),
    goal:           _s(j['Goal'] ?? j['goal'] ?? j['GoalType'] ?? j['goalType'], ''),
    targetWeight:   j['TargetWeight'] != null ? _d(j['TargetWeight'])
                  : j['targetWeight'] != null ? _d(j['targetWeight']) : null,
    age:            j['Age'] != null ? _i(j['Age'])
                  : j['age'] != null ? _i(j['age']) : null,
    gender:         _s(j['Gender'] ?? j['gender'], ''),
    bmi:            j['BMI'] != null ? _d(j['BMI'])
                  : j['bmi'] != null ? _d(j['bmi']) : null,
    dayStreak:      _i(j['DayStreak']    ?? j['dayStreak']),
    goalsAchieved:  _i(j['GoalsAchieved'] ?? j['goalsAchieved']),
  );

  // ── BMR/TDEE (Mifflin-St Jeor) ─────────────────────────────────────────────
  double get tdee {
    if (weight == null || height == null || age == null) return 2000;
    final double bmr = (gender?.toLowerCase() == 'female')
        ? 10 * weight! + 6.25 * height! - 5 * age! - 161
        : 10 * weight! + 6.25 * height! - 5 * age! + 5;
    return bmr * switch (activityLevel?.toLowerCase()) {
      'sedentary'  => 1.2,
      'light'      => 1.375,
      'moderate'   => 1.55,
      'active'     => 1.725,
      'veryactive' => 1.9,
      _            => 1.375,
    };
  }

  double get dailyCalorieTarget {
    return switch (goal?.toLowerCase()) {
      'weightloss' => tdee - 500,
      'weightgain' => tdee + 500,
      'musclegain' => tdee + 300,
      _            => tdee,
    };
  }
}

// ── Meal ──────────────────────────────────────────────────────────────────────
// Backend GET /meals returns: { MealID, UserID, MealName, Calories, Protein,
//   Carbs, Fats, MealDate, MealTime, MealType }
class MealModel {
  final int?    id;
  final String  name;
  final double  calories;
  final double? protein;
  final double? carbs;
  final double? fats;
  final double? fiber;
  final String? mealType;
  final String? date;
  final String? time;

  MealModel({
    this.id,
    required this.name,
    required this.calories,
    this.protein,
    this.carbs,
    this.fats,
    this.fiber,
    this.mealType,
    this.date,
    this.time,
  });

  factory MealModel.fromJson(Map<String, dynamic> j) => MealModel(
    id:        _i(j['MealID']   ?? j['mealID']   ?? j['id']),
    name:      _s(j['MealName'] ?? j['mealName'] ?? j['name']),
    calories:  _d(j['Calories'] ?? j['calories']),
    protein:   j['Protein']  != null ? _d(j['Protein'])  : j['protein']  != null ? _d(j['protein'])  : null,
    carbs:     j['Carbs']    != null ? _d(j['Carbs'])    : j['carbs']    != null ? _d(j['carbs'])    : null,
    fats:      j['Fats']     != null ? _d(j['Fats'])     : j['fats']     != null ? _d(j['fats'])     : null,
    fiber:     j['Fiber']    != null ? _d(j['Fiber'])    : j['fiber']    != null ? _d(j['fiber'])    : null,
    mealType:  _s(j['MealType'] ?? j['mealType'], ''),
    date:      _s(j['MealDate'] ?? j['mealDate'] ?? j['date'], ''),
    time:      _s(j['MealTime'] ?? j['mealTime'] ?? j['time'], ''),
  );

  Map<String, dynamic> toJson() => {
    'mealName': name,
    'calories': calories,
    if (protein != null) 'protein': protein,
    if (carbs   != null) 'carbs':   carbs,
    if (fats    != null) 'fats':    fats,
    if (fiber   != null) 'fiber':   fiber,
    if (mealType != null && mealType!.isNotEmpty) 'mealType': mealType,
    if (date    != null && date!.isNotEmpty) 'mealDate': date,
    if (time    != null && time!.isNotEmpty) 'mealTime': time,
  };
}

// ── Workout ───────────────────────────────────────────────────────────────────
// Backend GET /workouts returns: { WorkoutID, UserID, WorkoutDate, WorkoutType,
//   BurnedCalories, DurationMinutes }
class WorkoutModel {
  final int?    id;
  final String  type;
  final double  burnedCalories;
  final int     durationMinutes;
  final String? date;
  final String? notes;

  WorkoutModel({
    this.id,
    required this.type,
    required this.burnedCalories,
    required this.durationMinutes,
    this.date,
    this.notes,
  });

  factory WorkoutModel.fromJson(Map<String, dynamic> j) => WorkoutModel(
    id:              _i(j['WorkoutID']      ?? j['workoutID']      ?? j['id']),
    type:            _s(j['WorkoutType']    ?? j['workoutType']    ?? j['type'], 'Other'),
    burnedCalories:  _d(j['BurnedCalories'] ?? j['burnedCalories']),
    durationMinutes: _i(j['DurationMinutes'] ?? j['durationMinutes']),
    date:            _s(j['WorkoutDate'] ?? j['workoutDate'] ?? j['date'], ''),
    notes:           j['Notes'] != null ? _s(j['Notes']) : j['notes'] != null ? _s(j['notes']) : null,
  );

  Map<String, dynamic> toJson() => {
    'workoutType':      type,
    'burnedCalories':   burnedCalories,
    'durationMinutes':  durationMinutes,
    'workoutDate':      date,
    if (notes != null && notes!.isNotEmpty) 'notes': notes,
  };
}

// ── Water Intake ──────────────────────────────────────────────────────────────
// Backend GET /water-intake returns: { IntakeID, UserID, IntakeDate, IntakeTime,
//   Amount, AmountUnit, Source }
class WaterModel {
  final int?    id;
  final double  amount;
  final String? date;
  final String? time;

  WaterModel({this.id, required this.amount, this.date, this.time});

  factory WaterModel.fromJson(Map<String, dynamic> j) => WaterModel(
    id:     _i(j['IntakeID'] ?? j['intakeID'] ?? j['id']),
    amount: _d(j['Amount']   ?? j['amount']),
    date:   _s(j['IntakeDate'] ?? j['intakeDate'] ?? j['date'], ''),
    time:   _s(j['IntakeTime'] ?? j['intakeTime'] ?? j['time'], ''),
  );

  Map<String, dynamic> toJson() => {
    'amount':     amount,
    'amountUnit': 'ml',
    'source':     'Water',
    if (date != null && date!.isNotEmpty) 'intakeDate': date,
    if (time != null && time!.isNotEmpty) 'intakeTime': time,
  };
}

// ── Sleep ─────────────────────────────────────────────────────────────────────
// Backend GET /sleep returns: { SleepID, UserID, SleepDate, Hours,
//   SleepQuality, SleepStartTime, SleepEndTime }
class SleepModel {
  final int?    id;
  final double  hours;
  final String? quality;
  final String? date;

  SleepModel({this.id, required this.hours, this.quality, this.date});

  factory SleepModel.fromJson(Map<String, dynamic> j) => SleepModel(
    id:      _i(j['SleepID'] ?? j['sleepID'] ?? j['id']),
    hours:   _d(j['Hours']   ?? j['hours']),
    quality: j['SleepQuality'] != null ? _s(j['SleepQuality'])
           : j['sleepQuality'] != null ? _s(j['sleepQuality']) : null,
    date:    _s(j['SleepDate'] ?? j['sleepDate'] ?? j['date'], ''),
  );

  Map<String, dynamic> toJson() => {
    'hours':        hours,
    'sleepQuality': quality,
    if (date != null && date!.isNotEmpty) 'sleepDate': date,
  };
}

// ── Daily Summary ─────────────────────────────────────────────────────────────
// Backend GET /daily-summary returns:
//   totalCaloriesConsumed, totalCaloriesBurned, netCalories,
//   totalWaterIntake, sleepHours, dailyCalorieGoal, dailyWaterGoal
class DailySummary {
  final double totalCaloriesConsumed;
  final double totalCaloriesBurned;
  final double netCalories;
  final double totalWater;
  final double sleepHours;
  final int    steps;
  final int    activeMinutes;
  final double dailyCalorieGoal;
  final int    dailyStepGoal;
  final double dailyWaterGoal;

  const DailySummary({
    this.totalCaloriesConsumed = 0,
    this.totalCaloriesBurned   = 0,
    this.netCalories           = 0,
    this.totalWater            = 0,
    this.sleepHours            = 0,
    this.steps                 = 0,
    this.activeMinutes         = 0,
    this.dailyCalorieGoal      = 2000,
    this.dailyStepGoal         = 10000,
    this.dailyWaterGoal        = 2500,
  });

  factory DailySummary.fromJson(Map<String, dynamic> j) {
    // Water: backend uses 'totalWaterIntake' per the docs
    final water = _d(
      j['totalWaterIntake'] ?? j['totalWater'] ??
      j['TotalWaterIntake'] ?? j['TotalWater'],
    );
    return DailySummary(
      totalCaloriesConsumed: _d(j['totalCaloriesConsumed'] ?? j['TotalCaloriesConsumed']),
      totalCaloriesBurned:   _d(j['totalCaloriesBurned']   ?? j['TotalCaloriesBurned']),
      netCalories:           _d(j['netCalories']           ?? j['NetCalories']),
      totalWater:            water,
      sleepHours:            _d(j['sleepHours']            ?? j['SleepHours']),
      steps:                 _i(j['steps']                 ?? j['Steps']),
      activeMinutes:         _i(j['activeMinutes']         ?? j['ActiveMinutes']),
      dailyCalorieGoal:      _d(j['dailyCalorieGoal']      ?? j['DailyCalorieGoal'], 2000),
      dailyStepGoal:         _i(j['dailyStepGoal']         ?? j['DailyStepGoal'], 10000),
      dailyWaterGoal:        _d(j['dailyWaterGoal']        ?? j['DailyWaterGoal'],  2500),
    );
  }

  DailySummary copyWith({
    double? totalCaloriesConsumed,
    double? totalCaloriesBurned,
    double? netCalories,
    double? totalWater,
    double? sleepHours,
    int?    steps,
    int?    activeMinutes,
    double? dailyCalorieGoal,
    int?    dailyStepGoal,
    double? dailyWaterGoal,
  }) => DailySummary(
    totalCaloriesConsumed: totalCaloriesConsumed ?? this.totalCaloriesConsumed,
    totalCaloriesBurned:   totalCaloriesBurned   ?? this.totalCaloriesBurned,
    netCalories:           netCalories           ?? this.netCalories,
    totalWater:            totalWater            ?? this.totalWater,
    sleepHours:            sleepHours            ?? this.sleepHours,
    steps:                 steps                 ?? this.steps,
    activeMinutes:         activeMinutes         ?? this.activeMinutes,
    dailyCalorieGoal:      dailyCalorieGoal      ?? this.dailyCalorieGoal,
    dailyStepGoal:         dailyStepGoal         ?? this.dailyStepGoal,
    dailyWaterGoal:        dailyWaterGoal        ?? this.dailyWaterGoal,
  );

  double get calorieProgress =>
      dailyCalorieGoal > 0
          ? (totalCaloriesConsumed / dailyCalorieGoal).clamp(0.0, 1.0)
          : 0.0;

  double get waterProgress =>
      dailyWaterGoal > 0
          ? (totalWater / dailyWaterGoal).clamp(0.0, 1.0)
          : 0.0;

  double get stepProgress =>
      dailyStepGoal > 0
          ? (steps / dailyStepGoal).clamp(0.0, 1.0)
          : 0.0;

  double get overallProgress =>
      ((calorieProgress + waterProgress + stepProgress) / 3).clamp(0.0, 1.0);

  double get remainingCalories =>
      (dailyCalorieGoal - totalCaloriesConsumed).clamp(0, dailyCalorieGoal);
}

// ── Progress History ──────────────────────────────────────────────────────────
// Backend GET /progress-history returns: { ProgressID, UserID, ProgressDate, Weight }
class ProgressEntry {
  final String date;
  final double weight;

  ProgressEntry({required this.date, required this.weight});

  factory ProgressEntry.fromJson(Map<String, dynamic> j) => ProgressEntry(
    date:   _s(j['ProgressDate'] ?? j['progressDate'] ?? j['date']),
    weight: _d(j['Weight']       ?? j['weight']),
  );
}

// ── Notification ──────────────────────────────────────────────────────────────
// Backend GET /notifications returns: { NotificationID, UserID, Message,
//   IsRead, CreatedAt }
class NotificationModel {
  final int     id;
  final String  message;
  final bool    isRead;
  final String? createdAt;

  NotificationModel({
    required this.id,
    required this.message,
    required this.isRead,
    this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> j) =>
      NotificationModel(
        id:        _i(j['NotificationID'] ?? j['notificationID'] ?? j['id']),
        message:   _s(j['Message']        ?? j['message']),
        isRead:    j['IsRead'] == true || j['IsRead'] == 1 ||
                   j['isRead'] == true || j['isRead'] == 1,
        createdAt: j['CreatedAt'] != null ? _s(j['CreatedAt'])
                 : j['createdAt'] != null ? _s(j['createdAt']) : null,
      );
}
