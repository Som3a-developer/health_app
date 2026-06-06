import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/app_utils.dart';

class AppProvider extends ChangeNotifier {
  UserModel?               user;
  DailySummary?            summary;
  List<MealModel>          meals           = [];
  List<WorkoutModel>       workouts        = [];
  List<WaterModel>         waterEntries    = [];
  SleepModel?              todaySleep;
  List<ProgressEntry>      progressHistory = [];
  List<NotificationModel>  notifications   = [];
  List<Map<String, dynamic>> weeklyData    = [];
  Map<String, dynamic>?    activeGoal;

  bool loadingHome     = false;
  bool loadingMeals    = false;
  bool loadingWorkouts = false;
  bool loadingWater    = false;
  bool loadingProfile  = false;
  bool loadingProgress = false;

  String get today => AppUtils.todayStr();

  // ── Unwrap { data: {...} } or flat map ─────────────────────────────────────
  Map<String, dynamic> _unwrap(Map<String, dynamic> res) {
    final d = res['data'];
    if (d is Map<String, dynamic>) return d;
    return res;
  }

  // ── Extract list from any response shape ───────────────────────────────────
  List<Map<String, dynamic>> _list(Map<String, dynamic> res, List<String> keys) {
    for (final k in keys) {
      final v = res[k];
      if (v is List) return v.whereType<Map<String, dynamic>>().toList();
    }
    final d = res['data'];
    if (d is List) return d.whereType<Map<String, dynamic>>().toList();
    if (d is Map<String, dynamic>) {
      for (final k in keys) {
        final v = d[k];
        if (v is List) return v.whereType<Map<String, dynamic>>().toList();
      }
    }
    return [];
  }

  void _log(String fn, Object e, [StackTrace? st]) {
    debugPrint('[$fn] ERROR: $e');
    if (st != null) debugPrint(st.toString());
  }

  // ── Compute fields the backend doesn't return ──────────────────────────────
  // steps       → estimated from Walking/Running workouts (MET × time × distance factor)
  // activeMinutes → sum of all workout durations today
  // totalWater  → sum of all water intake entries today
  // sleepHours  → from GET /sleep for today

  int _computeSteps(List<WorkoutModel> ws) {
    // Rough estimate: 1 min walking ≈ 100 steps, running ≈ 150 steps
    int steps = 0;
    for (final w in ws) {
      switch (w.type.toLowerCase()) {
        case 'walking': steps += w.durationMinutes * 100; break;
        case 'running': steps += w.durationMinutes * 150; break;
        case 'hiking':  steps += w.durationMinutes * 110; break;
        default: break;
      }
    }
    return steps;
  }

  int _computeActiveMinutes(List<WorkoutModel> ws) =>
      ws.fold(0, (sum, w) => sum + w.durationMinutes);

  double _computeTotalWater(List<WaterModel> ws) =>
      ws.fold(0.0, (sum, w) => sum + w.amount);

  // ── Enrich summary with locally computed values ────────────────────────────
  DailySummary _enrich(
    DailySummary base, {
    required List<WorkoutModel> ws,
    required List<WaterModel>   water,
    required SleepModel?        sleep,
  }) {
    final computedSteps  = _computeSteps(ws);
    final computedActive = _computeActiveMinutes(ws);
    final computedWater  = _computeTotalWater(water);

    return base.copyWith(
      // only override if backend returned 0 (i.e. didn't calculate)
      steps:         base.steps > 0         ? base.steps         : computedSteps,
      activeMinutes: base.activeMinutes > 0  ? base.activeMinutes : computedActive,
      totalWater:    base.totalWater > 0     ? base.totalWater    : computedWater,
      sleepHours:    (base.sleepHours > 0)   ? base.sleepHours
                    : (sleep != null ? sleep.hours : 0),
    );
  }

  // ── loadHome ───────────────────────────────────────────────────────────────
  Future<void> loadHome() async {
    loadingHome = true;
    notifyListeners();
    try {
      // Fetch everything in parallel
      final results = await Future.wait([
        ApiService.getDailySummary(today),  // 0
        ApiService.getProfile(),            // 1
        ApiService.getWeeklyData(),         // 2
        ApiService.getGoals(),              // 3
        ApiService.getSleep(today),         // 4
        ApiService.getWater(today),         // 5
        ApiService.getWorkouts(today),      // 6
      ]);

      final rawSummary = DailySummary.fromJson(
          _unwrap(results[0] as Map<String, dynamic>));
      user       = UserModel.fromJson(_unwrap(results[1] as Map<String, dynamic>));
      weeklyData = results[2] as List<Map<String, dynamic>>;

      // Goals
      final goalsList = _list(results[3] as Map<String, dynamic>, ['goals', 'data']);
      if (goalsList.isNotEmpty) activeGoal = goalsList.last;

      // Sleep
      final sleepList = _list(results[4] as Map<String, dynamic>,
          ['sleep', 'sleepRecords', 'data']);
      if (sleepList.isNotEmpty) {
        todaySleep = SleepModel.fromJson(sleepList.last);
      }

      // Water entries
      waterEntries = _list(results[5] as Map<String, dynamic>,
          ['water', 'waterIntake', 'intakes', 'data'])
          .map(WaterModel.fromJson).toList();

      // Workouts
      workouts = _list(results[6] as Map<String, dynamic>,
          ['workouts', 'data'])
          .map(WorkoutModel.fromJson).toList();

      // Enrich summary with computed values
      summary = _enrich(rawSummary,
          ws: workouts, water: waterEntries, sleep: todaySleep);

    } catch (e, st) { _log('loadHome', e, st); }
    loadingHome = false;
    notifyListeners();
  }

  // ── loadMeals ──────────────────────────────────────────────────────────────
  Future<void> loadMeals() async {
    loadingMeals = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        ApiService.getMeals(today),
        ApiService.getDailySummary(today),
        ApiService.getWater(today),
        ApiService.getWorkouts(today),
        ApiService.getSleep(today),
      ]);
      meals = _list(results[0] as Map<String, dynamic>, ['meals', 'data'])
                  .map(MealModel.fromJson).toList();

      waterEntries = _list(results[2] as Map<String, dynamic>,
          ['water', 'waterIntake', 'intakes', 'data'])
          .map(WaterModel.fromJson).toList();

      workouts = _list(results[3] as Map<String, dynamic>, ['workouts', 'data'])
                     .map(WorkoutModel.fromJson).toList();

      final sleepList = _list(results[4] as Map<String, dynamic>,
          ['sleep', 'sleepRecords', 'data']);
      if (sleepList.isNotEmpty) todaySleep = SleepModel.fromJson(sleepList.last);

      final rawSummary = DailySummary.fromJson(
          _unwrap(results[1] as Map<String, dynamic>));
      summary = _enrich(rawSummary,
          ws: workouts, water: waterEntries, sleep: todaySleep);
    } catch (e, st) { _log('loadMeals', e, st); }
    loadingMeals = false;
    notifyListeners();
  }

  Future<bool> addMeal(Map<String, dynamic> data) async {
    try {
      final res = await ApiService.addMeal(data);
      if (_success(res)) { await loadMeals(); return true; }
      _log('addMeal', res['message'] ?? 'unknown');
    } catch (e, st) { _log('addMeal', e, st); }
    return false;
  }

  Future<bool> deleteMeal(int id) async {
    try {
      await ApiService.deleteMeal(id, today);
      meals.removeWhere((m) => m.id == id);
      notifyListeners();
      await loadMeals();
      return true;
    } catch (e, st) { _log('deleteMeal', e, st); }
    return false;
  }

  // ── loadWorkouts ───────────────────────────────────────────────────────────
  Future<void> loadWorkouts() async {
    loadingWorkouts = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        ApiService.getWorkouts(today),
        ApiService.getDailySummary(today),
        ApiService.getWater(today),
        ApiService.getSleep(today),
      ]);
      workouts = _list(results[0] as Map<String, dynamic>, ['workouts', 'data'])
                     .map(WorkoutModel.fromJson).toList();

      waterEntries = _list(results[2] as Map<String, dynamic>,
          ['water', 'waterIntake', 'intakes', 'data'])
          .map(WaterModel.fromJson).toList();

      final sleepList = _list(results[3] as Map<String, dynamic>,
          ['sleep', 'sleepRecords', 'data']);
      if (sleepList.isNotEmpty) todaySleep = SleepModel.fromJson(sleepList.last);

      final rawSummary = DailySummary.fromJson(
          _unwrap(results[1] as Map<String, dynamic>));
      summary = _enrich(rawSummary,
          ws: workouts, water: waterEntries, sleep: todaySleep);
    } catch (e, st) { _log('loadWorkouts', e, st); }
    loadingWorkouts = false;
    notifyListeners();
  }

  Future<bool> addWorkout(Map<String, dynamic> data) async {
    try {
      final res = await ApiService.addWorkout(data);
      if (_success(res)) { await loadWorkouts(); return true; }
      _log('addWorkout', res['message'] ?? 'unknown');
    } catch (e, st) { _log('addWorkout', e, st); }
    return false;
  }

  Future<bool> deleteWorkout(int id) async {
    try {
      await ApiService.deleteWorkout(id);
      workouts.removeWhere((w) => w.id == id);
      // recompute immediately without waiting for network
      if (summary != null) {
        summary = _enrich(summary!, ws: workouts,
            water: waterEntries, sleep: todaySleep);
      }
      notifyListeners();
      await loadWorkouts();
      return true;
    } catch (e, st) { _log('deleteWorkout', e, st); }
    return false;
  }

  // ── loadWater ──────────────────────────────────────────────────────────────
  Future<void> loadWater() async {
    loadingWater = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        ApiService.getWater(today),
        ApiService.getDailySummary(today),
        ApiService.getSleep(today),
      ]);
      waterEntries = _list(results[0] as Map<String, dynamic>,
          ['water', 'waterIntake', 'intakes', 'data'])
          .map(WaterModel.fromJson).toList();

      final sleepList = _list(results[2] as Map<String, dynamic>,
          ['sleep', 'sleepRecords', 'data']);
      if (sleepList.isNotEmpty) todaySleep = SleepModel.fromJson(sleepList.last);

      final rawSummary = DailySummary.fromJson(
          _unwrap(results[1] as Map<String, dynamic>));
      summary = _enrich(rawSummary,
          ws: workouts, water: waterEntries, sleep: todaySleep);
    } catch (e, st) { _log('loadWater', e, st); }
    loadingWater = false;
    notifyListeners();
  }

  Future<bool> addWater(double ml) async {
    try {
      final res = await ApiService.addWater({
        'amount':     ml,
        'amountUnit': 'ml',
        'source':     'Water',
        'intakeDate': today,
        'intakeTime': AppUtils.timeNow(),
      });
      if (_success(res)) { await loadWater(); return true; }
      _log('addWater', res['message'] ?? 'unknown');
    } catch (e, st) { _log('addWater', e, st); }
    return false;
  }

  double get totalWaterToday =>
      waterEntries.fold(0.0, (sum, w) => sum + w.amount);

  // ── loadSleep ──────────────────────────────────────────────────────────────
  Future<void> loadSleep() async {
    try {
      final res  = await ApiService.getSleep(today);
      final list = _list(res, ['sleep', 'sleepRecords', 'data']);
      if (list.isNotEmpty) {
        todaySleep = SleepModel.fromJson(list.last);
        // update summary sleep hours
        if (summary != null) {
          summary = summary!.copyWith(sleepHours: todaySleep!.hours);
        }
        notifyListeners();
      }
    } catch (e, st) { _log('loadSleep', e, st); }
  }

  Future<bool> logSleep({required double hours, required String quality}) async {
    try {
      final now        = DateTime.now();
      final sleepStart = DateTime(now.year, now.month, now.day - 1, 23, 0);
      final sleepEnd   = sleepStart.add(Duration(minutes: (hours * 60).round()));
      String fmt(DateTime d) =>
          '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')} '
          '${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}:00';

      final res = await ApiService.addSleep({
        'hours':          hours,
        'sleepQuality':   quality,
        'sleepDate':      today,
        'sleepStartTime': fmt(sleepStart),
        'sleepEndTime':   fmt(sleepEnd),
      });
      if (_success(res)) {
        todaySleep = SleepModel(hours: hours, quality: quality, date: today);
        if (summary != null) {
          summary = summary!.copyWith(sleepHours: hours);
        }
        notifyListeners();
        return true;
      }
      _log('logSleep', res['message'] ?? 'unknown');
    } catch (e, st) { _log('logSleep', e, st); }
    return false;
  }

  // ── Goals ──────────────────────────────────────────────────────────────────
  Future<void> loadGoals() async {
    try {
      final res  = await ApiService.getGoals();
      final list = _list(res, ['goals', 'data']);
      if (list.isNotEmpty) {
        activeGoal = list.last;
        // apply goal targets to summary
        if (summary != null) {
          final calGoal   = activeGoal!['dailyCalorieGoal'] ?? activeGoal!['DailyCalorieGoal'];
          final waterGoal = activeGoal!['dailyWaterGoal']   ?? activeGoal!['DailyWaterGoal'];
          summary = summary!.copyWith(
            dailyCalorieGoal: calGoal   != null ? (calGoal   as num).toDouble() : null,
            dailyWaterGoal:   waterGoal != null ? (waterGoal as num).toDouble() : null,
          );
        }
        notifyListeners();
      }
    } catch (e, st) { _log('loadGoals', e, st); }
  }

  Future<bool> saveGoal({
    required String goalType,
    required int    dailyCalorieGoal,
    required int    dailyWaterGoal,
    required int    workoutGoal,
  }) async {
    try {
      final existingId = activeGoal?['id'] ?? activeGoal?['goalID']
                       ?? activeGoal?['GoalID'];
      final payload = {
        'goalType':         goalType,
        'dailyCalorieGoal': dailyCalorieGoal,
        'dailyWaterGoal':   dailyWaterGoal,
        'workoutGoal':      workoutGoal,
        'goalStartDate':    today,
      };
      final res = existingId != null
          ? await ApiService.updateGoal(existingId as int, payload)
          : await ApiService.createGoal(payload);
      if (_success(res)) {
        await loadGoals();
        return true;
      }
      _log('saveGoal', res['message'] ?? 'unknown');
    } catch (e, st) { _log('saveGoal', e, st); }
    return false;
  }

  // ── Profile ────────────────────────────────────────────────────────────────
  Future<void> loadProfile() async {
    loadingProfile = true;
    notifyListeners();
    try {
      final res = await ApiService.getProfile();
      user = UserModel.fromJson(_unwrap(res));
    } catch (e, st) { _log('loadProfile', e, st); }
    loadingProfile = false;
    notifyListeners();
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    try {
      final res = await ApiService.updateProfile(data);
      if (_success(res)) { await loadProfile(); return true; }
      _log('updateProfile', res['message'] ?? 'unknown');
    } catch (e, st) { _log('updateProfile', e, st); }
    return false;
  }

  // ── Progress ───────────────────────────────────────────────────────────────
  Future<void> loadProgress() async {
    loadingProgress = true;
    notifyListeners();
    try {
      final res = await ApiService.getProgressHistory();
      progressHistory = _list(res, ['progress', 'progressHistory', 'data'])
                            .map(ProgressEntry.fromJson).toList();
    } catch (e, st) { _log('loadProgress', e, st); }
    loadingProgress = false;
    notifyListeners();
  }

  Future<bool> logWeight(double weight) async {
    try {
      final res = await ApiService.addProgress(
          {'progressDate': today, 'weight': weight});
      if (_success(res)) {
        await loadProgress();
        await ApiService.updateProfile({'weight': weight});
        await loadProfile();
        return true;
      }
      _log('logWeight', res['message'] ?? 'unknown');
    } catch (e, st) { _log('logWeight', e, st); }
    return false;
  }

  // ── Notifications ──────────────────────────────────────────────────────────
  Future<void> loadNotifications() async {
    try {
      final res = await ApiService.getNotifications();
      notifications = _list(res, ['notifications', 'data'])
                          .map(NotificationModel.fromJson).toList();
      notifyListeners();
    } catch (e, st) { _log('loadNotifications', e, st); }
  }

  Future<void> markNotificationRead(int id) async {
    try {
      await ApiService.markRead(id);
      final idx = notifications.indexWhere((n) => n.id == id);
      if (idx != -1) {
        final old = notifications[idx];
        notifications[idx] = NotificationModel(
          id: old.id, message: old.message,
          isRead: true, createdAt: old.createdAt,
        );
        notifyListeners();
      }
    } catch (e, st) { _log('markRead', e, st); }
  }

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  // ── Success check ──────────────────────────────────────────────────────────
  bool _success(Map<String, dynamic> res) {
    if (res['success'] == true) return true;
    if (res['id']      != null) return true;
    if (res['data']    != null) return true;
    final msg = res['message']?.toString().toLowerCase() ?? '';
    return msg.contains('success') || msg.contains('created') ||
           msg.contains('added')   || msg.contains('updated');
  }
}
