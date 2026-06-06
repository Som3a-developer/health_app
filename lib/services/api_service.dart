import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:5000/api';

  static Future<String?> getToken() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('auth_token');
  }

  static Future<void> saveToken(String token) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('auth_token', token);
  }

  static Future<void> clearToken() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('auth_token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _decode(http.Response res) {
    try {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      return {'success': false, 'message': 'Invalid server response'};
    }
  }

  static Future<Map<String, dynamic>> _get(String path) async {
    final res = await http.get(Uri.parse('$baseUrl$path'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  static Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final res = await http.post(Uri.parse('$baseUrl$path'),
        headers: await _headers(), body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  static Future<Map<String, dynamic>> _put(String path, Map<String, dynamic> body) async {
    final res = await http.put(Uri.parse('$baseUrl$path'),
        headers: await _headers(), body: jsonEncode(body))
        .timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  static Future<Map<String, dynamic>> _delete(String path) async {
    final res = await http.delete(Uri.parse('$baseUrl$path'), headers: await _headers())
        .timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  static Future<Map<String, dynamic>> _patch(String path, [Map<String, dynamic>? body]) async {
    final res = await http.patch(Uri.parse('$baseUrl$path'),
        headers: await _headers(), body: body != null ? jsonEncode(body) : null)
        .timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  // Auth
  static Future<Map<String, dynamic>> register({
    required String name, required String email, required String password,
    double? weight, double? height, int? age, String? gender,
    String? activityLevel, String? goal, double? targetWeight,
  }) => _post('/auth/register', {
    'name': name, 'email': email, 'password': password,
    if (weight != null) 'weight': weight,
    if (height != null) 'height': height,
    if (age != null) 'age': age,
    if (gender != null) 'gender': gender,
    if (activityLevel != null) 'activityLevel': activityLevel,
    if (goal != null) 'goal': goal,
    if (targetWeight != null) 'targetWeight': targetWeight,
  });

  static Future<Map<String, dynamic>> login({required String email, required String password}) =>
      _post('/auth/login', {'email': email, 'password': password});

  // Users
  static Future<Map<String, dynamic>> getProfile() => _get('/users/profile');
  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) =>
      _put('/users/profile', data);

  // Daily Summary
  static Future<Map<String, dynamic>> getDailySummary(String date) =>
      _get('/daily-summary?date=$date');

  // Meals
  static Future<Map<String, dynamic>> getMeals(String date) => _get('/meals?date=$date');
  static Future<Map<String, dynamic>> addMeal(Map<String, dynamic> meal) => _post('/meals', meal);
  static Future<Map<String, dynamic>> deleteMeal(int id, String date) =>
      _delete('/meals/$id?date=$date');

  // Workouts
  static Future<Map<String, dynamic>> getWorkouts(String date) => _get('/workouts?date=$date');
  static Future<Map<String, dynamic>> addWorkout(Map<String, dynamic> workout) =>
      _post('/workouts', workout);
  static Future<Map<String, dynamic>> deleteWorkout(int id) => _delete('/workouts/$id');

  // Water
  static Future<Map<String, dynamic>> getWater(String date) => _get('/water-intake?date=$date');
  static Future<Map<String, dynamic>> addWater(Map<String, dynamic> water) =>
      _post('/water-intake', water);

  // Sleep
  static Future<Map<String, dynamic>> getSleep(String date) => _get('/sleep?date=$date');
  static Future<Map<String, dynamic>> addSleep(Map<String, dynamic> sleep) =>
      _post('/sleep', sleep);

  // Goals
  static Future<Map<String, dynamic>> getGoals() => _get('/goals');
  static Future<Map<String, dynamic>> createGoal(Map<String, dynamic> goal) =>
      _post('/goals', goal);
  static Future<Map<String, dynamic>> updateGoal(int id, Map<String, dynamic> goal) =>
      _put('/goals/$id', goal);

  // Progress
  static Future<Map<String, dynamic>> getProgressHistory() => _get('/progress-history');
  static Future<Map<String, dynamic>> addProgress(Map<String, dynamic> data) =>
      _post('/progress-history', data);

  // Notifications
  static Future<Map<String, dynamic>> getNotifications() => _get('/notifications');
  static Future<Map<String, dynamic>> markRead(int id) => _patch('/notifications/$id/read');

  // Barcode – Open Food Facts (free, no key)
  static Future<Map<String, dynamic>?> lookupBarcode(String barcode) async {
    try {
      final res = await http.get(
        Uri.parse('https://world.openfoodfacts.org/api/v0/product/$barcode.json'),
      ).timeout(const Duration(seconds: 10));
      final data = jsonDecode(res.body);
      if (data['status'] == 1) {
        final p = data['product'];
        final n = p['nutriments'] ?? {};
        return {
          'name': p['product_name'] ?? 'Unknown Product',
          'calories': (n['energy-kcal_100g'] as num?)?.toDouble() ?? 0,
          'protein': (n['proteins_100g'] as num?)?.toDouble() ?? 0,
          'carbs': (n['carbohydrates_100g'] as num?)?.toDouble() ?? 0,
          'fats': (n['fat_100g'] as num?)?.toDouble() ?? 0,
          'fiber': (n['fiber_100g'] as num?)?.toDouble() ?? 0,
          'servingSize': p['serving_size'] ?? '100g',
        };
      }
    } catch (_) {}
    return null;
  }

  // Weekly summary helper
  static Future<List<Map<String, dynamic>>> getWeeklyData() async {
    final results = <Map<String, dynamic>>[];
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final dateStr = '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
      try {
        final s = await getDailySummary(dateStr);
        final data = s['data'] ?? s;
        results.add({
          'date': dateStr,
          'day': ['M','T','W','T','F','S','S'][d.weekday - 1],
          'calories': (data['totalCaloriesConsumed'] as num?)?.toDouble() ?? 0,
          'steps': data['steps'] ?? 0,
          'goalCalories': (data['dailyCalorieGoal'] as num?)?.toDouble() ?? 2000,
        });
      } catch (_) {
        results.add({
          'date': dateStr,
          'day': ['M','T','W','T','F','S','S'][d.weekday - 1],
          'calories': 0.0, 'steps': 0, 'goalCalories': 2000.0,
        });
      }
    }
    return results;
  }
}
