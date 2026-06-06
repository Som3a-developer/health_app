import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/form_widgets.dart';
import '../widgets/shared_widgets.dart';

class WaterSleepScreen extends StatefulWidget {
  const WaterSleepScreen({super.key});
  @override State<WaterSleepScreen> createState() => _WaterSleepScreenState();
}

class _WaterSleepScreenState extends State<WaterSleepScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;
  bool _addingWater = false;
  bool _addingSleep = false;

  // Sleep form
  double _sleepHours = 7.5;
  String _sleepQuality = 'Good';
  final List<String> _qualities = ['Poor', 'Fair', 'Good', 'Excellent'];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final p = context.read<AppProvider>();
      await Future.wait([p.loadWater(), p.loadSleep()]);
      // Pre-fill sleep slider from today's logged entry
      if (mounted && p.todaySleep != null) {
        setState(() {
          _sleepHours  = p.todaySleep!.hours;
          _sleepQuality = p.todaySleep!.quality ?? 'Good';
        });
      }
    });
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  Future<void> _addWater(double ml) async {
    setState(() => _addingWater = true);
    final ok = await context.read<AppProvider>().addWater(ml);
    if (mounted) {
      setState(() => _addingWater = false);
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Added ${ml.toInt()}ml 💧'),
          backgroundColor: const Color(0xFF4FC3F7), behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    }
  }

  Future<void> _logSleep() async {
    setState(() => _addingSleep = true);
    final ok = await context.read<AppProvider>().logSleep(hours: _sleepHours, quality: _sleepQuality);
    if (mounted) {
      setState(() => _addingSleep = false);
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Sleep logged: ${_sleepHours}h ${AppUtils.sleepEmoji(_sleepHours)}'),
          backgroundColor: AppColors.activityColor, behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(width: 40, height: 40,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textPrimary)),
              ),
              const SizedBox(width: 12),
              const Text('Water & Sleep', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            ]),
          ),
          const SizedBox(height: 16),
          // Tabs
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: TabBar(
              controller: _tab,
              labelColor: Colors.white, unselectedLabelColor: AppColors.textSecondary,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              indicator: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
              dividerColor: Colors.transparent,
              tabs: const [Tab(text: '💧 Water'), Tab(text: '😴 Sleep')],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _WaterTab(onAdd: _addWater, loading: _addingWater),
                _SleepTab(
                  hours: _sleepHours, quality: _sleepQuality, qualities: _qualities,
                  onHoursChanged: (v) => setState(() => _sleepHours = v),
                  onQualityChanged: (v) => setState(() => _sleepQuality = v),
                  onSave: _logSleep, loading: _addingSleep,
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _WaterTab extends StatelessWidget {
  final void Function(double) onAdd;
  final bool loading;
  const _WaterTab({required this.onAdd, required this.loading});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, p, _) {
      final total = p.totalWaterToday;
      final goal = p.summary?.dailyWaterGoal ?? 2500;
      final progress = (total / goal).clamp(0.0, 1.0);
      final cups = AppUtils.mlToCups(total);
      final goalCups = AppUtils.mlToCups(goal);

      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          // Progress card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(children: [
              CircularProgressWidget(
                progress: progress,
                centerText: '${total.toInt()}',
                subText: 'ml today',
                color: const Color(0xFF4FC3F7),
                size: 160, strokeWidth: 14,
              ),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _WaterStat(label: 'Consumed', value: '${total.toInt()} ml', color: const Color(0xFF4FC3F7)),
                _WaterStat(label: 'Goal', value: '${goal.toInt()} ml', color: AppColors.textPrimary),
                _WaterStat(label: 'Cups', value: '$cups / $goalCups', color: AppColors.primary),
              ]),
            ]),
          ),
          const SizedBox(height: 16),

          // Quick add buttons
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Quick Add', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _WaterBtn(ml: 150, label: '☕ 150ml', onTap: loading ? null : () => onAdd(150)),
                _WaterBtn(ml: 250, label: '🥤 250ml', onTap: loading ? null : () => onAdd(250)),
                _WaterBtn(ml: 350, label: '🍶 350ml', onTap: loading ? null : () => onAdd(350)),
                _WaterBtn(ml: 500, label: '🧴 500ml', onTap: loading ? null : () => onAdd(500)),
              ]),
            ]),
          ),
          const SizedBox(height: 16),

          // Cup visualizer
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Daily Progress', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10, runSpacing: 10,
                children: List.generate(goalCups, (i) => Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: i < cups ? const Color(0xFF4FC3F7) : const Color(0xFF4FC3F7).withOpacity(.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.water_drop_rounded,
                      color: i < cups ? Colors.white : const Color(0xFF4FC3F7).withOpacity(.4), size: 18),
                )),
              ),
              const SizedBox(height: 10),
              Text('$cups of $goalCups cups (250ml each)',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 32),
        ]),
      );
    });
  }
}

class _WaterStat extends StatelessWidget {
  final String label, value; final Color color;
  const _WaterStat({required this.label, required this.value, required this.color});
  @override Widget build(BuildContext context) => Column(children: [
    Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: color)),
    Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
  ]);
}

class _WaterBtn extends StatelessWidget {
  final double ml; final String label; final VoidCallback? onTap;
  const _WaterBtn({required this.ml, required this.label, this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF4FC3F7).withOpacity(.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF4FC3F7).withOpacity(.3)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF4FC3F7))),
    ),
  );
}

class _SleepTab extends StatelessWidget {
  final double hours;
  final String quality;
  final List<String> qualities;
  final ValueChanged<double> onHoursChanged;
  final ValueChanged<String> onQualityChanged;
  final VoidCallback onSave;
  final bool loading;

  const _SleepTab({
    required this.hours, required this.quality, required this.qualities,
    required this.onHoursChanged, required this.onQualityChanged,
    required this.onSave, required this.loading,
  });

  Color _qualityColor(String q) => switch (q) {
    'Poor' => Colors.red, 'Fair' => Colors.orange,
    'Good' => AppColors.primary, _ => Colors.blueAccent,
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        // Sleep duration card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(AppUtils.sleepEmoji(hours), style: const TextStyle(fontSize: 48)),
            ]),
            const SizedBox(height: 12),
            Text('${hours.toStringAsFixed(1)} hours', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            Text(_sleepLabel(hours), style: TextStyle(color: AppUtils.sleepColor(hours), fontWeight: FontWeight.w500)),
            const SizedBox(height: 20),
            Slider(
              value: hours, min: 1, max: 12, divisions: 22,
              activeColor: AppColors.activityColor,
              inactiveColor: AppColors.activityColor.withOpacity(.2),
              onChanged: onHoursChanged,
            ),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: const [
              Text('1h', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              Text('6h', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              Text('12h', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ]),
          ]),
        ),
        const SizedBox(height: 16),

        // Sleep quality
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Sleep Quality', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
            const SizedBox(height: 14),
            Row(children: qualities.map((q) => Expanded(child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onQualityChanged(q),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: quality == q ? _qualityColor(q).withOpacity(.12) : AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: quality == q ? _qualityColor(q) : Colors.transparent, width: 1.5),
                  ),
                  child: Text(q, textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                          color: quality == q ? _qualityColor(q) : AppColors.textSecondary)),
                ),
              ),
            ))).toList()),
          ]),
        ),
        const SizedBox(height: 16),

        // Sleep tips
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.activityColor.withOpacity(.08),
            borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.activityColor.withOpacity(.2))),
          child: Row(children: [
            const Icon(Icons.tips_and_updates_rounded, color: AppColors.activityColor, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(_sleepTip(hours), style: const TextStyle(color: AppColors.activityColor, fontSize: 13))),
          ]),
        ),
        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity, height: 56,
          child: ElevatedButton(
            onPressed: loading ? null : onSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.activityColor, foregroundColor: Colors.white,
              elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            child: loading
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                : const Text('Log Sleep', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(height: 32),
      ]),
    );
  }

  String _sleepLabel(double h) {
    if (h < 6) return 'Not enough sleep';
    if (h < 7) return 'Below recommended';
    if (h <= 9) return 'Great sleep! 👍';
    return 'A bit too much';
  }

  String _sleepTip(double h) {
    if (h < 6) return 'Adults need 7-9 hours for optimal health. Try going to bed earlier tonight.';
    if (h < 7) return 'You\'re close! Aim for at least 7 hours to feel your best.';
    if (h <= 9) return 'Perfect! Consistent 7-9 hour sleep helps muscle recovery and mental clarity.';
    return 'Sleeping more than 9 hours regularly may affect your energy levels.';
  }
}
