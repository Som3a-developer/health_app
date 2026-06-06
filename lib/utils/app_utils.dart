import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppUtils {
  // ── Date helpers ───────────────────────────────────────────────────────────
  static String todayStr() {
    final t = DateTime.now();
    return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  }

  static String formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String displayDate(String isoDate) {
    try {
      final d = DateTime.parse(isoDate);
      final months = [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ];
      return '${d.day} ${months[d.month]}';
    } catch (_) {
      return isoDate;
    }
  }

  static String timeNow() {
    final t = DateTime.now();
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:00';
  }

  static String greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  // ── Number formatting ──────────────────────────────────────────────────────
  static String commas(num n) => n.toInt().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');

  static String pct(double v) => '${(v * 100).clamp(0, 100).toInt()}%';

  // ── Calorie burn estimation ────────────────────────────────────────────────
  /// MET-based burn: calories = MET × weight(kg) × hours
  static double estimateBurn({
    required String workoutType,
    required int minutes,
    double weightKg = 70,
  }) {
    final met = switch (workoutType.toLowerCase()) {
      'running' => 9.8,
      'cycling' => 7.5,
      'swimming' => 8.0,
      'walking' => 3.5,
      'gym' || 'weightlifting' => 5.0,
      'yoga' => 2.5,
      'hiit' => 10.0,
      'dancing' => 5.5,
      _ => 4.0,
    };
    return met * weightKg * (minutes / 60);
  }

  // ── BMI ───────────────────────────────────────────────────────────────────
  static double bmi(double weightKg, double heightCm) =>
      weightKg / ((heightCm / 100) * (heightCm / 100));

  static String bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }

  static Color bmiColor(double bmi) {
    if (bmi < 18.5) return Colors.blue;
    if (bmi < 25) return AppColors.primary;
    if (bmi < 30) return Colors.orange;
    return Colors.red;
  }

  // ── Goal label ────────────────────────────────────────────────────────────
  static String goalLabel(String? goal) => switch (goal?.toLowerCase()) {
        'weightloss' => 'Weight Loss',
        'weightgain' => 'Weight Gain',
        'musclegain' => 'Muscle Gain',
        _ => 'Maintain',
      };

  static Color goalColor(String? goal) => switch (goal?.toLowerCase()) {
        'weightloss' => AppColors.caloriesColor,
        'weightgain' => AppColors.primary,
        'musclegain' => AppColors.activityColor,
        _ => Colors.blueAccent,
      };

  // ── Water cups helper (250ml per cup) ─────────────────────────────────────
  static int mlToCups(double ml) => (ml / 250).floor();
  static double cupsToMl(int cups) => cups * 250.0;

  // ── Macros color ──────────────────────────────────────────────────────────
  static Color macroColor(String macro) => switch (macro.toLowerCase()) {
        'protein' => AppColors.caloriesColor,
        'carbs' => AppColors.primary,
        'fat' || 'fats' => AppColors.activityColor,
        _ => Colors.grey,
      };

  // ── Sleep quality ─────────────────────────────────────────────────────────
  static String sleepEmoji(double hours) {
    if (hours >= 8) return '😴';
    if (hours >= 6) return '😐';
    return '😫';
  }

  static Color sleepColor(double hours) {
    if (hours >= 8) return AppColors.primary;
    if (hours >= 6) return Colors.orange;
    return Colors.red;
  }
}
