import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/shared_widgets.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadHome();
      context.read<AppProvider>().loadNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, p, _) {
        final s = p.summary;
        final user = p.user;
        final isLoading = p.loadingHome && s == null;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: RefreshIndicator(
            onRefresh: p.loadHome,
            color: AppColors.primary,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(AppUtils.greeting(),
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                              const SizedBox(height: 2),
                              Text(user?.name.split(' ').first ?? 'there',
                                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                            ]),
                            Row(children: [
                              _NotifBell(count: p.unreadCount),
                            ]),
                          ],
                        ),
                        const SizedBox(height: 20),

                        if (isLoading) ...[
                          _shimmerCard(height: 160),
                          const SizedBox(height: 16),
                          _shimmerGrid(),
                        ] else ...[
                          // Progress card
                          _ProgressCard(summary: s),
                          const SizedBox(height: 16),

                          // Stats grid
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            crossAxisSpacing: 12, mainAxisSpacing: 12,
                            childAspectRatio: 1.3,
                            children: [
                              StatCard(
                                label: 'Calories', value: AppUtils.commas(s?.totalCaloriesConsumed ?? 0),
                                unit: 'Kcal', icon: Icons.local_fire_department_rounded,
                                iconColor: AppColors.caloriesColor, iconBg: AppColors.caloriesColor.withOpacity(.12),
                              ),
                              StatCard(
                                label: 'Steps', value: AppUtils.commas(s?.steps ?? 0),
                                unit: 'Steps', icon: Icons.directions_walk_rounded,
                                iconColor: AppColors.primary, iconBg: AppColors.primary.withOpacity(.12),
                              ),
                              StatCard(
                                label: 'Water', value: '${(s?.totalWater ?? 0).toInt()}',
                                unit: 'ml', icon: Icons.water_drop_rounded,
                                iconColor: const Color(0xFF4FC3F7), iconBg: const Color(0xFF4FC3F7).withOpacity(.12),
                              ),
                              StatCard(
                                label: 'Sleep', value: '${(s?.sleepHours ?? 0).toStringAsFixed(1)}',
                                unit: 'hrs', icon: Icons.bedtime_rounded,
                                iconColor: AppColors.activityColor, iconBg: AppColors.activityColor.withOpacity(.12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Calorie balance card
                          _CalorieBalanceCard(summary: s),
                          const SizedBox(height: 16),

                          // Weekly chart
                          _WeeklyChart(weeklyData: p.weeklyData),
                          const SizedBox(height: 16),

                          // BMI card
                          if (user?.weight != null && user?.height != null)
                            _BmiCard(user: user!),
                          const SizedBox(height: 100),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _shimmerCard({double height = 120}) => Container(
    height: height,
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
  );
  Widget _shimmerGrid() => GridView.count(
    shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
    crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.3,
    children: List.generate(4, (_) => _shimmerCard(height: 90)),
  );
}

class _NotifBell extends StatelessWidget {
  final int count;
  const _NotifBell({required this.count});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
    child: Container(
      width: 44, height: 44,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Stack(children: [
        const Center(child: Icon(Icons.notifications_outlined, color: AppColors.textPrimary, size: 22)),
        if (count > 0) Positioned(
          top: 8, right: 8,
          child: Container(
            width: 10, height: 10,
            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
          ),
        ),
      ]),
    ),
  );
}

class _ProgressCard extends StatelessWidget {
  final dynamic summary;
  const _ProgressCard({this.summary});
  @override
  Widget build(BuildContext context) {
    final pct = summary?.overallProgress ?? 0.0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2ECC8F), Color(0xFF1AAE76)],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text("Today's Progress", style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 8),
          Text('${(pct * 100).toInt()}%',
              style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800, color: Colors.white)),
          const SizedBox(height: 4),
          Text(pct >= 1.0 ? '🎉 Daily goal reached!' : 'Keep going, Almost there',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct, minHeight: 6,
              backgroundColor: Colors.white.withOpacity(.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ])),
        const SizedBox(width: 16),
        CircularProgressWidget(
          progress: pct, centerText: '', color: Colors.white.withOpacity(.9),
          size: 80, strokeWidth: 8,
        ),
      ]),
    );
  }
}

class _CalorieBalanceCard extends StatelessWidget {
  final dynamic summary;
  const _CalorieBalanceCard({this.summary});
  @override
  Widget build(BuildContext context) {
    final consumed = summary?.totalCaloriesConsumed ?? 0;
    final burned = summary?.totalCaloriesBurned ?? 0;
    final goal = summary?.dailyCalorieGoal ?? 2000;
    final remaining = (goal - consumed + burned).clamp(0, 9999);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Calorie Balance', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _CalStat(label: 'Goal', value: AppUtils.commas(goal), color: AppColors.textPrimary, icon: Icons.flag_rounded),
          _CalStat(label: 'Eaten', value: AppUtils.commas(consumed), color: AppColors.caloriesColor, icon: Icons.restaurant_rounded),
          _CalStat(label: 'Burned', value: AppUtils.commas(burned), color: AppColors.primary, icon: Icons.local_fire_department_rounded),
          _CalStat(label: 'Left', value: AppUtils.commas(remaining), color: Colors.blueAccent, icon: Icons.battery_charging_full_rounded),
        ]),
      ]),
    );
  }
}

class _CalStat extends StatelessWidget {
  final String label, value;
  final Color color;
  final IconData icon;
  const _CalStat({required this.label, required this.value, required this.color, required this.icon});
  @override
  Widget build(BuildContext context) => Column(children: [
    Container(
      width: 36, height: 36,
      decoration: BoxDecoration(color: color.withOpacity(.1), shape: BoxShape.circle),
      child: Icon(icon, color: color, size: 18),
    ),
    const SizedBox(height: 6),
    Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
    Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
  ]);
}

class _WeeklyChart extends StatelessWidget {
  final List<Map<String, dynamic>> weeklyData;
  const _WeeklyChart({required this.weeklyData});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader(title: 'Weekly Overview'),
        const SizedBox(height: 20),
        SizedBox(
          height: 110,
          child: weeklyData.isEmpty
              ? const Center(child: Text('No data yet', style: TextStyle(color: AppColors.textSecondary)))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: weeklyData.map((d) {
                    final cal = (d['calories'] as num?)?.toDouble() ?? 0;
                    final goal = (d['goalCalories'] as num?)?.toDouble() ?? 2000;
                    final progress = goal > 0 ? (cal / goal).clamp(0.0, 1.0) : 0.0;
                    final isToday = d['date'] == AppUtils.todayStr();
                    return _WeekBar(day: d['day'] ?? '', progress: progress, isToday: isToday);
                  }).toList(),
                ),
        ),
      ]),
    );
  }
}

class _WeekBar extends StatelessWidget {
  final String day;
  final double progress;
  final bool isToday;
  const _WeekBar({required this.day, required this.progress, required this.isToday});
  @override
  Widget build(BuildContext context) => Column(mainAxisAlignment: MainAxisAlignment.end, children: [
    Container(
      width: 28, height: (90 * progress).clamp(8, 90),
      decoration: BoxDecoration(
        color: isToday ? AppColors.primary : AppColors.primary.withOpacity(.25),
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    const SizedBox(height: 6),
    Text(day, style: TextStyle(
      fontSize: 11, fontWeight: isToday ? FontWeight.w700 : FontWeight.normal,
      color: isToday ? AppColors.textPrimary : AppColors.textSecondary,
    )),
  ]);
}

class _BmiCard extends StatelessWidget {
  final dynamic user;
  const _BmiCard({required this.user});
  @override
  Widget build(BuildContext context) {
    final bmi = AppUtils.bmi(user.weight!, user.height!);
    final cat = AppUtils.bmiCategory(bmi);
    final color = AppUtils.bmiColor(bmi);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Row(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(16)),
          child: Icon(Icons.monitor_weight_outlined, color: color, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('BMI', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          Text(bmi.toStringAsFixed(1), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          Text(cat, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (user.goal != null) Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppUtils.goalColor(user.goal).withOpacity(.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(AppUtils.goalLabel(user.goal),
                style: TextStyle(color: AppUtils.goalColor(user.goal), fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ]),
      ]),
    );
  }
}
