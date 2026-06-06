import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/shared_widgets.dart';
import 'settings_screen.dart';
import 'progress_screen.dart';
import 'water_sleep_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadProfile();
      context.read<AppProvider>().loadProgress();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, p, _) {
      final user = p.user;
      final s = p.summary;
      final calories = s?.totalCaloriesConsumed ?? 0;
      final goalCal = s?.dailyCalorieGoal ?? 2000;
      final steps = s?.steps ?? 0;
      final stepGoal = s?.dailyStepGoal ?? 10000;
      final activeMin = s?.activeMinutes ?? 0;

      return Scaffold(
        backgroundColor: AppColors.background,
        body: RefreshIndicator(
          onRefresh: () async { await p.loadProfile(); await p.loadProgress(); },
          color: AppColors.primary,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Header
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Your account', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                      const Text('Profile', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                    ]),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))
                          .then((_) => p.loadProfile()),
                      child: Container(width: 44, height: 44,
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.settings_rounded, size: 22, color: AppColors.textPrimary)),
                    ),
                  ]),
                  const SizedBox(height: 20),

                  // Profile card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                    child: Row(children: [
                      Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                        child: const Icon(Icons.person_rounded, color: Colors.white, size: 40),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(user?.name ?? 'Loading...', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        Text(AppUtils.goalLabel(user?.goal), style: TextStyle(color: AppUtils.goalColor(user?.goal), fontSize: 13, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 10),
                        Row(children: [
                          _ProfileStat(value: '${user?.dayStreak ?? 0}', label: 'Day\nStreak'),
                          const SizedBox(width: 24),
                          _ProfileStat(value: '${user?.goalsAchieved ?? 0}', label: 'Goals\nAchieved'),
                          const SizedBox(width: 24),
                          if (user?.weight != null && user?.height != null)
                            _ProfileStat(value: AppUtils.bmi(user!.weight!, user.height!).toStringAsFixed(1), label: 'BMI'),
                        ]),
                      ])),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  // Body stats
                  if (user?.weight != null || user?.height != null)
                    _BodyStatsCard(user: user),

                  const SizedBox(height: 16),

                  // Weekly rings
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        const Icon(Icons.track_changes_rounded, color: AppColors.primary, size: 18),
                        const SizedBox(width: 6),
                        const Text("This Week", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
                      ]),
                      const SizedBox(height: 16),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                        CircularProgressWidget(progress: s?.calorieProgress ?? 0.75, centerText: AppUtils.pct(s?.calorieProgress ?? 0.75), subText: 'Calories', color: AppColors.caloriesColor, size: 90, strokeWidth: 8),
                        CircularProgressWidget(progress: s?.stepProgress ?? 0.84, centerText: AppUtils.pct(s?.stepProgress ?? 0.84), subText: 'Steps', color: AppColors.primary, size: 90, strokeWidth: 8),
                        CircularProgressWidget(progress: (activeMin / 60).clamp(0,1), centerText: AppUtils.pct((activeMin/60).clamp(0,1)), subText: 'Activity', color: AppColors.activityColor, size: 90, strokeWidth: 8),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 16),

                  // Quick actions
                  Row(children: [
                    Expanded(child: _QuickAction(
                      icon: Icons.water_drop_rounded, color: const Color(0xFF4FC3F7),
                      label: 'Water & Sleep',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WaterSleepScreen())).then((_) => p.loadHome()),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: _QuickAction(
                      icon: Icons.show_chart_rounded, color: AppColors.primary,
                      label: 'Progress',
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProgressScreen())),
                    )),
                  ]),
                  const SizedBox(height: 16),

                  // Daily goals
                  const SectionHeader(title: 'Daily Goals'),
                  const SizedBox(height: 12),
                  _GoalRow(icon: Icons.local_fire_department_rounded, iconColor: AppColors.caloriesColor, iconBg: AppColors.caloriesColor.withOpacity(.1),
                    title: 'Daily Calories', subtitle: '${calories.toInt()} kcal', goalText: 'Goal: ${goalCal.toInt()}',
                    progress: (calories / goalCal).clamp(0.0, 1.0), progressColor: AppColors.caloriesColor,
                    percent: AppUtils.pct((calories / goalCal).clamp(0, 1))),
                  const SizedBox(height: 10),
                  _GoalRow(icon: Icons.directions_walk_rounded, iconColor: AppColors.primary, iconBg: AppColors.primary.withOpacity(.1),
                    title: 'Daily Steps', subtitle: '${steps} steps', goalText: 'Goal: $stepGoal',
                    progress: (steps / stepGoal).clamp(0.0, 1.0), progressColor: AppColors.primary,
                    percent: AppUtils.pct((steps / stepGoal).clamp(0, 1))),
                  const SizedBox(height: 10),
                  _GoalRow(icon: Icons.timer_rounded, iconColor: AppColors.activityColor, iconBg: AppColors.activityColor.withOpacity(.1),
                    title: 'Active Minutes', subtitle: '$activeMin min', goalText: 'Goal: 60',
                    progress: (activeMin / 60).clamp(0.0, 1.0), progressColor: AppColors.activityColor,
                    percent: AppUtils.pct((activeMin / 60).clamp(0, 1))),
                  const SizedBox(height: 10),
                  _GoalRow(icon: Icons.water_drop_rounded, iconColor: const Color(0xFF4FC3F7), iconBg: const Color(0xFF4FC3F7).withOpacity(.1),
                    title: 'Water Intake', subtitle: '${s?.totalWater.toInt() ?? 0} ml', goalText: 'Goal: ${s?.dailyWaterGoal.toInt() ?? 2500} ml',
                    progress: s?.waterProgress ?? 0, progressColor: const Color(0xFF4FC3F7),
                    percent: AppUtils.pct(s?.waterProgress ?? 0)),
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

class _ProfileStat extends StatelessWidget {
  final String value, label;
  const _ProfileStat({required this.value, required this.label});
  @override Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
    Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 10)),
  ]);
}

class _BodyStatsCard extends StatelessWidget {
  final dynamic user;
  const _BodyStatsCard({this.user});
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      if (user?.weight != null) _BodyStat(label: 'Weight', value: '${user.weight}', unit: 'kg', icon: Icons.monitor_weight_outlined, color: AppColors.caloriesColor),
      if (user?.height != null) _BodyStat(label: 'Height', value: '${user.height}', unit: 'cm', icon: Icons.height_rounded, color: AppColors.primary),
      if (user?.targetWeight != null) _BodyStat(label: 'Target', value: '${user.targetWeight}', unit: 'kg', icon: Icons.flag_rounded, color: AppColors.activityColor),
      if (user?.age != null) _BodyStat(label: 'Age', value: '${user.age}', unit: 'yrs', icon: Icons.cake_outlined, color: Colors.blueAccent),
    ]),
  );
}

class _BodyStat extends StatelessWidget {
  final String label, value, unit; final IconData icon; final Color color;
  const _BodyStat({required this.label, required this.value, required this.unit, required this.icon, required this.color});
  @override Widget build(BuildContext context) => Column(children: [
    Container(width: 40, height: 40, decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: color, size: 20)),
    const SizedBox(height: 6),
    RichText(text: TextSpan(children: [
      TextSpan(text: value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      TextSpan(text: ' $unit', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
    ])),
    Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
  ]);
}

class _QuickAction extends StatelessWidget {
  final IconData icon; final Color color; final String label; final VoidCallback onTap;
  const _QuickAction({required this.icon, required this.color, required this.label, required this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(.2))),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
      ]),
    ),
  );
}

class _GoalRow extends StatelessWidget {
  final IconData icon; final Color iconColor, iconBg, progressColor;
  final String title, subtitle, goalText, percent;
  final double progress;
  const _GoalRow({required this.icon, required this.iconColor, required this.iconBg,
    required this.title, required this.subtitle, required this.goalText,
    required this.progress, required this.progressColor, required this.percent});
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
    child: Row(children: [
      Container(width: 44, height: 44, decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: iconColor, size: 22)),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
          Text(percent, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: progress, minHeight: 7,
            backgroundColor: AppColors.progressBackground,
            valueColor: AlwaysStoppedAnimation<Color>(progressColor))),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
          Text(goalText, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
        ]),
      ])),
    ]),
  );
}
