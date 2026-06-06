import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/shared_widgets.dart';
import 'add_workout_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});
  @override State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppProvider>().loadWorkouts());
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, p, _) {
      final s = p.summary;
      final steps = s?.steps ?? 0;
      final stepGoal = s?.dailyStepGoal ?? 10000;
      final activeMin = s?.activeMinutes ?? 0;
      final burned = s?.totalCaloriesBurned ?? 0;
      final stepsLeft = (stepGoal - steps).clamp(0, stepGoal);

      return Scaffold(
        backgroundColor: AppColors.background,
        body: RefreshIndicator(
          onRefresh: p.loadWorkouts, color: AppColors.primary,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Stay active', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                      const Text('Activity', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                    ]),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddWorkoutScreen()))
                          .then((_) => p.loadWorkouts()),
                      child: Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 20),

                  // Steps banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF2ECC8F), Color(0xFF1AAE76)],
                          begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(.2), borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.directions_walk_rounded, color: Colors.white, size: 24),
                        ),
                        const Spacer(),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          const Text('Goal', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          Text(AppUtils.commas(stepGoal), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                        ]),
                      ]),
                      const SizedBox(height: 12),
                      const Text("Today's Steps", style: TextStyle(color: Colors.white70, fontSize: 13)),
                      Text(AppUtils.commas(steps), style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      ClipRRect(borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: s?.stepProgress ?? 0, minHeight: 8,
                          backgroundColor: Colors.white.withOpacity(.3),
                          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('$stepsLeft steps to reach your goal', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  // Active min + Calories burned
                  Row(children: [
                    Expanded(child: _StatMini(
                      icon: Icons.timer_rounded, iconColor: const Color(0xFFEC4899),
                      iconBg: const Color(0xFFEC4899).withOpacity(.12),
                      value: '$activeMin', label: 'Active Minutes',
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _StatMini(
                      icon: Icons.bolt_rounded, iconColor: AppColors.caloriesColor,
                      iconBg: AppColors.caloriesColor.withOpacity(.12),
                      value: '${burned.toInt()}', label: 'Calories Burned',
                    )),
                  ]),
                  const SizedBox(height: 16),

                  // Hourly chart
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text('Hourly Activity', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
                        Row(children: const [
                          Icon(Icons.trending_up_rounded, color: AppColors.primary, size: 16),
                          SizedBox(width: 4),
                          Text('+12%', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 13)),
                        ]),
                      ]),
                      const SizedBox(height: 16),
                      SizedBox(height: 110, child: CustomPaint(painter: _LineChartPainter(), size: Size.infinite)),
                      const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: const [
                        Text('6AM', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                        Text('9AM', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                        Text('12PM', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                        Text('3PM', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                        Text('6PM', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  // Workouts list
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Today\'s Workouts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                    Text('${p.workouts.length} logged', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ]),
                  const SizedBox(height: 12),

                  if (p.workouts.isEmpty)
                    _EmptyWorkout(onAdd: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddWorkoutScreen())).then((_) => p.loadWorkouts()))
                  else
                    ...p.workouts.map((w) => _WorkoutCard(workout: w, onDelete: () => p.deleteWorkout(w.id!))),

                  const SizedBox(height: 16),
                  // Breakdown
                  _BreakdownCard(workouts: p.workouts),
                  const SizedBox(height: 100),
                ]),
              ),
            ),
          ]),
        ),
      );
    });
  }
}

class _StatMini extends StatelessWidget {
  final IconData icon; final Color iconColor, iconBg;
  final String value, label;
  const _StatMini({required this.icon, required this.iconColor, required this.iconBg, required this.value, required this.label});
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 36, height: 36,
        decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 20)),
      const SizedBox(height: 12),
      Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
      Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
    ]),
  );
}

class _WorkoutCard extends StatelessWidget {
  final dynamic workout; final VoidCallback onDelete;
  const _WorkoutCard({required this.workout, required this.onDelete});

  IconData _icon() => switch (workout.type.toLowerCase()) {
    'running' => Icons.directions_run_rounded,
    'walking' => Icons.directions_walk_rounded,
    'cycling' => Icons.directions_bike_rounded,
    'gym' || 'weightlifting' => Icons.fitness_center_rounded,
    'yoga' => Icons.self_improvement_rounded,
    'swimming' => Icons.pool_rounded,
    _ => Icons.sports_rounded,
  };

  @override Widget build(BuildContext context) => Dismissible(
    key: Key('workout-${workout.id}'),
    direction: DismissDirection.endToStart,
    background: Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.red.shade400, borderRadius: BorderRadius.circular(18)),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      child: const Icon(Icons.delete_rounded, color: Colors.white),
    ),
    onDismissed: (_) => onDelete(),
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Container(width: 44, height: 44,
          decoration: BoxDecoration(color: AppColors.primary.withOpacity(.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(_icon(), color: AppColors.primary, size: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(workout.type, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.textPrimary)),
          Text('${workout.durationMinutes} min', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ])),
        Text('${workout.burnedCalories.toInt()} kcal',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.caloriesColor)),
      ]),
    ),
  );
}

class _BreakdownCard extends StatelessWidget {
  final List<dynamic> workouts;
  const _BreakdownCard({required this.workouts});
  @override Widget build(BuildContext context) {
    if (workouts.isEmpty) return const SizedBox();
    final total = workouts.fold<double>(0, (s, w) => s + w.durationMinutes);
    final byType = <String, double>{};
    for (final w in workouts) {
      byType[w.type] = (byType[w.type] ?? 0) + w.durationMinutes;
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Activity Breakdown', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        ...byType.entries.toList().asMap().entries.map((e) {
          final colors = [AppColors.primary, AppColors.caloriesColor, AppColors.activityColor, Colors.blueAccent];
          final color = colors[e.key % colors.length];
          final pct = total > 0 ? e.value.value / total : 0.0;
          return LabeledProgressBar(label: e.value.key, progress: pct, color: color, trailingText: '${(pct * 100).toInt()}%');
        }),
      ]),
    );
  }
}

class _EmptyWorkout extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyWorkout({required this.onAdd});
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
    child: Column(children: [
      const Icon(Icons.fitness_center_rounded, size: 48, color: AppColors.textSecondary),
      const SizedBox(height: 12),
      const Text('No workouts logged', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      const SizedBox(height: 4),
      const Text('Add a workout to track your activity', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
      const SizedBox(height: 16),
      ElevatedButton.icon(
        onPressed: onAdd, icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Add Workout'),
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      ),
    ]),
  );
}

class _LineChartPainter extends CustomPainter {
  final List<double> data = [0.2, 0.45, 0.35, 0.6, 0.8, 0.55, 0.7, 0.4, 0.65, 0.9, 0.5, 0.75];
  @override void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.primary..strokeWidth = 2..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    final fillPaint = Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [AppColors.primary.withOpacity(.15), AppColors.primary.withOpacity(0)],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))..style = PaintingStyle.fill;
    if (data.isEmpty) return;
    final xStep = size.width / (data.length - 1);
    final points = data.asMap().entries.map((e) =>
        Offset(e.key * xStep, size.height - (e.value * size.height * .85) - 8)).toList();
    final fillPath = Path()..moveTo(points.first.dx, size.height);
    for (final p in points) fillPath.lineTo(p.dx, p.dy);
    fillPath.lineTo(points.last.dx, size.height); fillPath.close();
    canvas.drawPath(fillPath, fillPaint);
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i-1]; final curr = points[i];
      linePath.cubicTo((prev.dx+curr.dx)/2, prev.dy, (prev.dx+curr.dx)/2, curr.dy, curr.dx, curr.dy);
    }
    canvas.drawPath(linePath, paint);
    for (final p in points) {
      canvas.drawCircle(p, 4, Paint()..color = AppColors.primary);
      canvas.drawCircle(p, 3, Paint()..color = Colors.white..style = PaintingStyle.fill);
    }
  }
  @override bool shouldRepaint(covariant CustomPainter _) => false;
}
