import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/form_widgets.dart';

class AddWorkoutScreen extends StatefulWidget {
  const AddWorkoutScreen({super.key});
  @override State<AddWorkoutScreen> createState() => _AddWorkoutScreenState();
}

class _AddWorkoutScreenState extends State<AddWorkoutScreen> {
  final _durationCtrl = TextEditingController();
  final _burnedCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _type = 'Running';
  bool _loading = false;
  bool _autoCalc = true;
  double _userWeight = 70;

  final List<Map<String, dynamic>> _types = [
    {'label': 'Running', 'icon': Icons.directions_run_rounded, 'color': const Color(0xFF2ECC8F)},
    {'label': 'Walking', 'icon': Icons.directions_walk_rounded, 'color': const Color(0xFF4FC3F7)},
    {'label': 'Cycling', 'icon': Icons.directions_bike_rounded, 'color': const Color(0xFFE07B54)},
    {'label': 'Gym', 'icon': Icons.fitness_center_rounded, 'color': const Color(0xFF9B8FE8)},
    {'label': 'Yoga', 'icon': Icons.self_improvement_rounded, 'color': const Color(0xFFEC4899)},
    {'label': 'Swimming', 'icon': Icons.pool_rounded, 'color': const Color(0xFF26C6DA)},
    {'label': 'HIIT', 'icon': Icons.flash_on_rounded, 'color': const Color(0xFFFF7043)},
    {'label': 'Other', 'icon': Icons.sports_rounded, 'color': const Color(0xFF78909C)},
  ];

  @override
  void initState() {
    super.initState();
    _userWeight = context.read<AppProvider>().user?.weight ?? 70;
    _durationCtrl.addListener(_recalculate);
  }

  @override
  void dispose() {
    _durationCtrl.dispose();
    _burnedCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _recalculate() {
    if (!_autoCalc) return;
    final min = int.tryParse(_durationCtrl.text) ?? 0;
    if (min > 0) {
      final cal = AppUtils.estimateBurn(workoutType: _type, minutes: min, weightKg: _userWeight);
      _burnedCtrl.text = cal.toStringAsFixed(0);
    }
  }

  Future<void> _submit() async {
    if (_durationCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter duration'), backgroundColor: Colors.red));
      return;
    }
    setState(() => _loading = true);
    final ok = await context.read<AppProvider>().addWorkout({
      'workoutType': _type,
      'durationMinutes': int.tryParse(_durationCtrl.text) ?? 0,
      'burnedCalories': double.tryParse(_burnedCtrl.text) ?? 0,
      'workoutDate': AppUtils.todayStr(),
      'notes': _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    });
    if (mounted) {
      if (ok) Navigator.pop(context);
      else {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to add workout'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
              const Text('Add Workout', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            ]),
            const SizedBox(height: 24),

            const FieldLabel(label: 'Workout Type'),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.85,
              children: _types.map((t) {
                final isSelected = _type == t['label'];
                return GestureDetector(
                  onTap: () { setState(() => _type = t['label']); _recalculate(); },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color: isSelected ? (t['color'] as Color).withOpacity(.15) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: isSelected ? t['color'] as Color : Colors.transparent, width: 2),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(t['icon'] as IconData, color: isSelected ? t['color'] as Color : AppColors.textSecondary, size: 26),
                      const SizedBox(height: 6),
                      Text(t['label'] as String, textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
                              color: isSelected ? t['color'] as Color : AppColors.textSecondary)),
                    ]),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const FieldLabel(label: 'Duration (min)'),
                const SizedBox(height: 8),
                AppTextField(controller: _durationCtrl, hint: '30', icon: Icons.timer_rounded, keyboardType: TextInputType.number),
              ])),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const FieldLabel(label: 'Calories Burned'),
                  const Spacer(),
                  GestureDetector(
                    onTap: () { setState(() => _autoCalc = !_autoCalc); if (_autoCalc) _recalculate(); },
                    child: Row(children: [
                      Icon(Icons.auto_awesome_rounded, size: 14, color: _autoCalc ? AppColors.primary : AppColors.textSecondary),
                      const SizedBox(width: 3),
                      Text('Auto', style: TextStyle(fontSize: 11, color: _autoCalc ? AppColors.primary : AppColors.textSecondary)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 8),
                AppTextField(controller: _burnedCtrl, hint: '0', icon: Icons.local_fire_department_rounded,
                    keyboardType: TextInputType.number),
              ])),
            ]),
            const SizedBox(height: 14),

            const FieldLabel(label: 'Notes (optional)'),
            const SizedBox(height: 8),
            AppTextField(controller: _notesCtrl, hint: 'e.g. Morning run around the park', icon: Icons.note_outlined),
            const SizedBox(height: 14),

            // Estimated burn info
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(.08),
                  borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  'Calorie burn is estimated using MET values × your weight (${_userWeight.toInt()}kg) × duration',
                  style: const TextStyle(color: AppColors.primary, fontSize: 12),
                )),
              ]),
            ),
            const SizedBox(height: 32),
            PrimaryButton(label: 'Log Workout', loading: _loading, onTap: _submit),
            const SizedBox(height: 32),
          ]),
        ),
      ),
    );
  }
}
