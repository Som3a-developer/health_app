import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/form_widgets.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _targetWeightCtrl = TextEditingController();
  final _calGoalCtrl = TextEditingController(text: '2000');
  final _stepGoalCtrl = TextEditingController(text: '10000');
  final _waterGoalCtrl = TextEditingController(text: '2500');

  String _gender = 'Male';
  String _activityLevel = 'Moderate';
  String _goal = 'Maintain';

  bool _hydrationReminder = true;
  bool _sleepReminder = true;
  bool _workoutReminder = false;
  bool _mealReminder = true;
  bool _saving = false;

  final List<String> _genders = ['Male', 'Female'];
  final List<Map<String, String>> _activityLevels = [
    {'value': 'Sedentary', 'label': 'Sedentary', 'desc': 'Little or no exercise'},
    {'value': 'Light', 'label': 'Light', 'desc': '1-3 days/week'},
    {'value': 'Moderate', 'label': 'Moderate', 'desc': '3-5 days/week'},
    {'value': 'Active', 'label': 'Active', 'desc': '6-7 days/week'},
    {'value': 'VeryActive', 'label': 'Very Active', 'desc': 'Twice daily'},
  ];
  final List<Map<String, String>> _goals = [
    {'value': 'WeightLoss', 'label': 'Weight Loss', 'icon': '📉'},
    {'value': 'Maintain', 'label': 'Maintain', 'icon': '⚖️'},
    {'value': 'WeightGain', 'label': 'Weight Gain', 'icon': '📈'},
    {'value': 'MuscleGain', 'label': 'Muscle Gain', 'icon': '💪'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefill());
  }

  void _prefill() {
    final p    = context.read<AppProvider>();
    final user = p.user;
    if (user == null) return;
    _nameCtrl.text        = user.name;
    _weightCtrl.text      = user.weight?.toString() ?? '';
    _heightCtrl.text      = user.height?.toString() ?? '';
    _ageCtrl.text         = user.age?.toString() ?? '';
    _targetWeightCtrl.text = user.targetWeight?.toString() ?? '';
    if (user.gender != null) _gender = user.gender!;
    if (user.activityLevel != null) _activityLevel = user.activityLevel!;
    if (user.goal != null) {
      final match = _goals.where((g) => g['value']!.toLowerCase() == user.goal!.toLowerCase()).firstOrNull;
      if (match != null) _goal = match['value']!;
    }
    // Pre-fill daily targets from active goal (POST /goals response)
    final ag = p.activeGoal;
    if (ag != null) {
      final calGoal   = ag['dailyCalorieGoal'] ?? ag['calorieGoal'];
      final waterGoal = ag['dailyWaterGoal']   ?? ag['waterGoal'];
      final workGoal  = ag['workoutGoal']      ?? ag['activeMinutesGoal'];
      if (calGoal   != null) _calGoalCtrl.text   = calGoal.toString();
      if (waterGoal != null) _waterGoalCtrl.text  = waterGoal.toString();
      if (workGoal  != null) _stepGoalCtrl.text   = workGoal.toString();
    }
    setState(() {});
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _weightCtrl, _heightCtrl, _ageCtrl, _targetWeightCtrl, _calGoalCtrl, _stepGoalCtrl, _waterGoalCtrl]) c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    // 1. Update user profile
    final profileOk = await context.read<AppProvider>().updateProfile({
      'name': _nameCtrl.text.trim(),
      if (_weightCtrl.text.isNotEmpty)      'weight': double.tryParse(_weightCtrl.text),
      if (_heightCtrl.text.isNotEmpty)      'height': double.tryParse(_heightCtrl.text),
      if (_ageCtrl.text.isNotEmpty)         'age': int.tryParse(_ageCtrl.text),
      if (_targetWeightCtrl.text.isNotEmpty) 'targetWeight': double.tryParse(_targetWeightCtrl.text),
      'gender': _gender,
      'activityLevel': _activityLevel,
      'goal': _goal,
    });

    // 2. Save / update daily goals via POST /goals or PUT /goals/:id
    final goalOk = await context.read<AppProvider>().saveGoal(
      goalType:         _goal,
      dailyCalorieGoal: int.tryParse(_calGoalCtrl.text)   ?? 2000,
      dailyWaterGoal:   int.tryParse(_waterGoalCtrl.text)  ?? 2500,
      workoutGoal:      int.tryParse(_stepGoalCtrl.text)   ?? 60,
    );

    if (mounted) {
      setState(() => _saving = false);
      final ok = profileOk && goalOk;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? '✓ Settings saved' : 'Saved partially — check connection'),
        backgroundColor: ok ? AppColors.primary : Colors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text('Sign out', style: TextStyle(fontWeight: FontWeight.w700)),
      content: const Text('Are you sure you want to sign out?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600))),
      ],
    ));
    if (ok == true) {
      await ApiService.clearToken();
      if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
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
              const Text('Settings', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            ]),
            const SizedBox(height: 24),

            // Profile info
            _SectionTitle(title: 'Profile Information'),
            const SizedBox(height: 12),
            _Card(child: Column(children: [
              Center(child: Stack(children: [
                Container(width: 80, height: 80, decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(24)),
                  child: const Icon(Icons.person_rounded, color: Colors.white, size: 44)),
                Positioned(bottom: 0, right: 0, child: Container(width: 26, height: 26,
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.white, width: 2)),
                  child: const Icon(Icons.edit_rounded, color: Colors.white, size: 13))),
              ])),
              const SizedBox(height: 20),
              _InlineField(label: 'Full Name', controller: _nameCtrl, icon: Icons.person_outline_rounded),
              const _RowDivider(),
              Row(children: [
                Expanded(child: _InlineField(label: 'Weight (kg)', controller: _weightCtrl, icon: Icons.monitor_weight_outlined, keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _InlineField(label: 'Height (cm)', controller: _heightCtrl, icon: Icons.height_rounded, keyboardType: TextInputType.number)),
              ]),
              const _RowDivider(),
              Row(children: [
                Expanded(child: _InlineField(label: 'Age', controller: _ageCtrl, icon: Icons.cake_outlined, keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _InlineField(label: 'Target Weight (kg)', controller: _targetWeightCtrl, icon: Icons.flag_rounded, keyboardType: TextInputType.number)),
              ]),
              const _RowDivider(),
              // Gender
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Gender', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Row(children: _genders.map((g) => Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _gender = g),
                    child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _gender == g ? AppColors.primary : AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(g, textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _gender == g ? Colors.white : AppColors.textSecondary)),
                    ),
                  ),
                ))).toList()),
              ]),
            ])),
            const SizedBox(height: 20),

            // Goal
            _SectionTitle(title: 'My Goal'),
            const SizedBox(height: 12),
            _Card(child: Column(children: _goals.map((g) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: () => setState(() => _goal = g['value']!),
                child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _goal == g['value'] ? AppUtils.goalColor(g['value']).withOpacity(.1) : AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _goal == g['value'] ? AppUtils.goalColor(g['value']) : Colors.transparent, width: 1.5),
                  ),
                  child: Row(children: [
                    Text(g['icon']!, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(g['label']!, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14,
                      color: _goal == g['value'] ? AppUtils.goalColor(g['value']) : AppColors.textPrimary))),
                    if (_goal == g['value']) Icon(Icons.check_circle_rounded, color: AppUtils.goalColor(g['value']), size: 20),
                  ]),
                ),
              ),
            )).toList())),
            const SizedBox(height: 20),

            // Activity level
            _SectionTitle(title: 'Activity Level'),
            const SizedBox(height: 12),
            _Card(child: Column(children: _activityLevels.map((a) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GestureDetector(
                onTap: () => setState(() => _activityLevel = a['value']!),
                child: AnimatedContainer(duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _activityLevel == a['value'] ? AppColors.primary.withOpacity(.08) : AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _activityLevel == a['value'] ? AppColors.primary : Colors.transparent, width: 1.5),
                  ),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a['label']!, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14,
                        color: _activityLevel == a['value'] ? AppColors.primary : AppColors.textPrimary)),
                      Text(a['desc']!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ])),
                    if (_activityLevel == a['value']) const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 20),
                  ]),
                ),
              ),
            )).toList())),
            const SizedBox(height: 20),

            // Daily goals
            _SectionTitle(title: 'Daily Targets'),
            const SizedBox(height: 12),
            _Card(child: Column(children: [
              _GoalField(icon: Icons.local_fire_department_rounded, iconColor: AppColors.caloriesColor, label: 'Calorie Goal', unit: 'kcal', controller: _calGoalCtrl),
              const _RowDivider(),
              _GoalField(icon: Icons.directions_walk_rounded, iconColor: AppColors.primary, label: 'Step Goal', unit: 'steps', controller: _stepGoalCtrl),
              const _RowDivider(),
              _GoalField(icon: Icons.water_drop_outlined, iconColor: const Color(0xFF4FC3F7), label: 'Water Goal', unit: 'ml', controller: _waterGoalCtrl),
            ])),
            const SizedBox(height: 20),

            // Notifications
            _SectionTitle(title: 'Notifications'),
            const SizedBox(height: 12),
            _Card(child: Column(children: [
              _Toggle(icon: Icons.water_drop_outlined, iconColor: const Color(0xFF4FC3F7), title: 'Hydration Reminders', subtitle: 'Every hour', value: _hydrationReminder, onChanged: (v) => setState(() => _hydrationReminder = v)),
              const _RowDivider(),
              _Toggle(icon: Icons.bedtime_outlined, iconColor: AppColors.activityColor, title: 'Sleep Reminder', subtitle: 'Nightly at 9 PM', value: _sleepReminder, onChanged: (v) => setState(() => _sleepReminder = v)),
              const _RowDivider(),
              _Toggle(icon: Icons.fitness_center_rounded, iconColor: AppColors.primary, title: 'Workout Reminder', subtitle: 'Daily at 7 AM', value: _workoutReminder, onChanged: (v) => setState(() => _workoutReminder = v)),
              const _RowDivider(),
              _Toggle(icon: Icons.restaurant_rounded, iconColor: AppColors.caloriesColor, title: 'Meal Reminder', subtitle: 'Before each meal', value: _mealReminder, onChanged: (v) => setState(() => _mealReminder = v)),
            ])),
            const SizedBox(height: 20),

            // Save button
            PrimaryButton(label: 'Save Changes', loading: _saving, onTap: _save),
            const SizedBox(height: 16),

            // Logout
            _Card(child: _ActionRow(icon: Icons.logout_rounded, iconColor: Colors.red.shade400,
              iconBg: Colors.red.shade50, title: 'Sign Out', titleColor: Colors.red.shade500, onTap: _logout)),
            const SizedBox(height: 40),
          ]),
        ),
      ),
    );
  }
}

// Sub-widgets
class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});
  @override Widget build(BuildContext context) => Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary));
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
    child: child);
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();
  @override Widget build(BuildContext context) => const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider(height: 1, color: Color(0xFFF0F0F0)));
}

class _InlineField extends StatelessWidget {
  final String label; final TextEditingController controller; final IconData icon; final TextInputType? keyboardType;
  const _InlineField({required this.label, required this.controller, required this.icon, this.keyboardType});
  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Icon(icon, color: AppColors.textSecondary, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        TextField(controller: controller, keyboardType: keyboardType,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero)),
      ])),
    ]),
  );
}

class _GoalField extends StatelessWidget {
  final IconData icon; final Color iconColor; final String label, unit; final TextEditingController controller;
  const _GoalField({required this.icon, required this.iconColor, required this.label, required this.unit, required this.controller});
  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(children: [
      Container(width: 34, height: 34, decoration: BoxDecoration(color: iconColor.withOpacity(.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 16)),
      const SizedBox(width: 12),
      Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: AppColors.textPrimary))),
      SizedBox(width: 90, child: TextField(controller: controller, keyboardType: TextInputType.number, textAlign: TextAlign.end,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        decoration: InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero,
          suffixText: unit, suffixStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12)))),
    ]),
  );
}

class _Toggle extends StatelessWidget {
  final IconData icon; final Color iconColor; final String title, subtitle; final bool value; final ValueChanged<bool> onChanged;
  const _Toggle({required this.icon, required this.iconColor, required this.title, required this.subtitle, required this.value, required this.onChanged});
  @override Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Container(width: 34, height: 34, decoration: BoxDecoration(color: iconColor.withOpacity(.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 16)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: AppColors.textPrimary)),
        Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
      ])),
      Switch(value: value, onChanged: onChanged, activeColor: AppColors.primary, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap),
    ]),
  );
}

class _ActionRow extends StatelessWidget {
  final IconData icon; final Color iconColor; final Color? iconBg, titleColor; final String title; final VoidCallback? onTap;
  const _ActionRow({required this.icon, required this.iconColor, this.iconBg, required this.title, this.titleColor, this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: onTap, behavior: HitTestBehavior.opaque,
    child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: iconBg ?? iconColor.withOpacity(.12), borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: iconColor, size: 18)),
      const SizedBox(width: 12),
      Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: titleColor ?? AppColors.textPrimary))),
      const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 20),
    ])),
  );
}
