import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/form_widgets.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});
  @override State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final _weightCtrl = TextEditingController();
  bool _logging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<AppProvider>().loadProgress());
  }

  @override
  void dispose() { _weightCtrl.dispose(); super.dispose(); }

  Future<void> _logWeight() async {
    final w = double.tryParse(_weightCtrl.text);
    if (w == null) return;
    setState(() => _logging = true);
    final ok = await context.read<AppProvider>().logWeight(w);
    if (mounted) {
      setState(() => _logging = false);
      _weightCtrl.clear();
      if (ok) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Weight logged: ${w}kg'),
        backgroundColor: AppColors.primary, behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, p, _) {
      final history = p.progressHistory;
      final user = p.user;

      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 16),
              Row(children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(width: 40, height: 40,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textPrimary)),
                ),
                const SizedBox(width: 12),
                const Text('Progress', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              ]),
              const SizedBox(height: 24),

              // Log weight
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Log Today\'s Weight', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: AppTextField(
                      controller: _weightCtrl, hint: 'e.g. 72.5',
                      icon: Icons.monitor_weight_outlined, keyboardType: TextInputType.number,
                    )),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 56, width: 100,
                      child: ElevatedButton(
                        onPressed: _logging ? null : _logWeight,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary, foregroundColor: Colors.white,
                          elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _logging
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Log', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(height: 16),

              // Stats summary
              if (user != null && history.isNotEmpty)
                _ProgressStats(history: history, user: user),
              const SizedBox(height: 16),

              // Weight chart
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Weight History', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
                  const SizedBox(height: 16),
                  if (p.loadingProgress)
                    const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  else if (history.isEmpty)
                    const Center(child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('No weight entries yet.\nStart logging to see your progress!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                    ))
                  else ...[
                    SizedBox(height: 180, child: _WeightChart(history: history, targetWeight: user?.targetWeight)),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: history.reversed.take(10).map((e) => Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Column(children: [
                          Text('${e.weight}kg', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary)),
                          Text(AppUtils.displayDate(e.date), style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                        ]),
                      )).toList()),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 32),
            ]),
          ),
        ),
      );
    });
  }
}

class _ProgressStats extends StatelessWidget {
  final List<dynamic> history; final dynamic user;
  const _ProgressStats({required this.history, required this.user});
  @override Widget build(BuildContext context) {
    final latest = history.last.weight as double;
    final first = history.first.weight as double;
    final change = latest - first;
    final target = user?.targetWeight as double?;
    final remaining = target != null ? (latest - target).abs() : null;

    return Row(children: [
      Expanded(child: _StatBox(label: 'Current', value: '${latest}kg', color: AppColors.primary)),
      const SizedBox(width: 10),
      Expanded(child: _StatBox(
        label: 'Change', value: '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)}kg',
        color: change <= 0 ? AppColors.primary : AppColors.caloriesColor,
      )),
      if (remaining != null) ...[
        const SizedBox(width: 10),
        Expanded(child: _StatBox(label: 'To Goal', value: '${remaining.toStringAsFixed(1)}kg', color: AppColors.activityColor)),
      ],
    ]);
  }
}

class _StatBox extends StatelessWidget {
  final String label, value; final Color color;
  const _StatBox({required this.label, required this.value, required this.color});
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
      Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
    ]),
  );
}

class _WeightChart extends StatelessWidget {
  final List<dynamic> history;
  final double? targetWeight;
  const _WeightChart({required this.history, this.targetWeight});

  @override Widget build(BuildContext context) {
    return CustomPaint(painter: _WeightChartPainter(history: history, targetWeight: targetWeight), size: Size.infinite);
  }
}

class _WeightChartPainter extends CustomPainter {
  final List<dynamic> history;
  final double? targetWeight;
  _WeightChartPainter({required this.history, this.targetWeight});

  @override void paint(Canvas canvas, Size size) {
    if (history.length < 2) return;
    final weights = history.map((e) => e.weight as double).toList();
    final minW = weights.reduce((a, b) => a < b ? a : b) - 1;
    final maxW = weights.reduce((a, b) => a > b ? a : b) + 1;
    final range = maxW - minW;
    if (range == 0) return;

    final xStep = size.width / (weights.length - 1);

    Offset toPoint(int i, double w) => Offset(i * xStep, size.height - ((w - minW) / range) * size.height * 0.85 - 10);

    final points = weights.asMap().entries.map((e) => toPoint(e.key, e.value)).toList();

    // Fill
    final fillPath = Path()..moveTo(points.first.dx, size.height);
    for (final p in points) fillPath.lineTo(p.dx, p.dy);
    fillPath.lineTo(points.last.dx, size.height); fillPath.close();
    canvas.drawPath(fillPath, Paint()
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [AppColors.primary.withOpacity(.2), AppColors.primary.withOpacity(0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill);

    // Line
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i-1]; final curr = points[i];
      linePath.cubicTo((prev.dx+curr.dx)/2, prev.dy, (prev.dx+curr.dx)/2, curr.dy, curr.dx, curr.dy);
    }
    canvas.drawPath(linePath, Paint()..color = AppColors.primary..strokeWidth = 2.5..style = PaintingStyle.stroke..strokeCap = StrokeCap.round);

    // Target line
    if (targetWeight != null && targetWeight! >= minW && targetWeight! <= maxW) {
      final ty = size.height - ((targetWeight! - minW) / range) * size.height * 0.85 - 10;
      canvas.drawLine(Offset(0, ty), Offset(size.width, ty),
        Paint()..color = AppColors.caloriesColor.withOpacity(.5)..strokeWidth = 1.5..style = PaintingStyle.stroke
          ..shader = null);
    }

    // Dots
    for (final p in points) {
      canvas.drawCircle(p, 5, Paint()..color = AppColors.primary);
      canvas.drawCircle(p, 3.5, Paint()..color = Colors.white..style = PaintingStyle.fill);
    }
  }

  @override bool shouldRepaint(covariant CustomPainter _) => true;
}
