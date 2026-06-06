import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/form_widgets.dart';
import '../main.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  // Page 1
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _passCtrl     = TextEditingController();
  final _confirmCtrl  = TextEditingController();
  bool _obscurePass = true, _obscureConfirm = true;

  // Page 2
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _ageCtrl    = TextEditingController();
  final _targetCtrl = TextEditingController();
  String _gender        = 'Male';
  String _activityLevel = 'Moderate';

  // Page 3
  String _goal = 'Maintain';

  bool    _loading = false;
  String? _error;             // BUG 1 FIX: shown globally, not inside _Page1 only

  final _form1 = GlobalKey<FormState>();
  final _form2 = GlobalKey<FormState>();

  final List<Map<String, String>> _goals = [
    {'value': 'WeightLoss', 'label': 'Lose Weight',     'icon': '📉', 'desc': 'Reduce body fat with a calorie deficit'},
    {'value': 'Maintain',   'label': 'Maintain Weight', 'icon': '⚖️', 'desc': 'Stay at current weight'},
    {'value': 'WeightGain', 'label': 'Gain Weight',     'icon': '📈', 'desc': 'Increase weight with calorie surplus'},
    {'value': 'MuscleGain', 'label': 'Build Muscle',    'icon': '💪', 'desc': 'Gain lean muscle mass'},
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    for (final c in [_nameCtrl, _emailCtrl, _passCtrl, _confirmCtrl,
                     _weightCtrl, _heightCtrl, _ageCtrl, _targetCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  void _nextPage() {
    setState(() => _error = null); // clear error on navigation
    if (_page == 0 && !(_form1.currentState?.validate() ?? false)) return;
    if (_page == 1 && !(_form2.currentState?.validate() ?? false)) return;
    if (_page < 2) {
      setState(() => _page++);
      _pageCtrl.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      _submit();
    }
  }

  void _prevPage() {
    setState(() => _error = null);
    if (_page > 0) {
      setState(() => _page--);
      _pageCtrl.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      Navigator.pop(context);
    }
  }

  // Default calorie goals per goal type (used for POST /goals after register)
  int _defaultCalorieGoal() => switch (_goal.toLowerCase()) {
    'weightloss' => 1600,
    'weightgain' => 2500,
    'musclegain' => 2400,
    _            => 2000,
  };

  Future<void> _submit() async {
    setState(() { _loading = true; _error = null; });
    try {
      // Step 1 — Register user
      final res = await ApiService.register(
        name:          _nameCtrl.text.trim(),
        email:         _emailCtrl.text.trim(),
        password:      _passCtrl.text,
        weight:        double.tryParse(_weightCtrl.text),
        height:        double.tryParse(_heightCtrl.text),
        age:           int.tryParse(_ageCtrl.text),
        gender:        _gender,
        activityLevel: _activityLevel,
        goal:          _goal,
        targetWeight:  double.tryParse(_targetCtrl.text),
      );

      final token = res['token'] ?? res['data']?['token'];
      if (token == null) {
        setState(() => _error = res['message'] ?? 'Registration failed. Try again.');
        return;
      }

      await ApiService.saveToken(token);

      // Step 2 — Create initial goals entry (BUG 3 FIX)
      await context.read<AppProvider>().saveGoal(
        goalType:         _goal,
        dailyCalorieGoal: _defaultCalorieGoal(),
        dailyWaterGoal:   2500,
        workoutGoal:      60,
      );

      // Step 3 — Pre-load all home data
      await context.read<AppProvider>().loadHome();

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainShell()),
          (_) => false,
        );
      }
    } catch (_) {
      setState(() => _error = 'Connection error. Check your server.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(children: [
          // ── Header ──────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(children: [
              GestureDetector(
                onTap: _prevPage,
                child: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Create Account',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                Text('Step ${_page + 1} of 3',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ])),
            ]),
          ),
          const SizedBox(height: 12),

          // ── Step indicator ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: List.generate(3, (i) => Expanded(
                child: Container(
                  height: 4,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: i <= _page ? AppColors.primary : AppColors.progressBackground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              )),
            ),
          ),
          const SizedBox(height: 16),

          // ── BUG 1 FIX: error banner shown at top, visible on ALL pages ───
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(children: [
                  Icon(Icons.error_outline_rounded, color: Colors.red.shade400, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!,
                      style: TextStyle(color: Colors.red.shade700, fontSize: 13))),
                  GestureDetector(
                    onTap: () => setState(() => _error = null),
                    child: Icon(Icons.close_rounded, color: Colors.red.shade300, size: 16),
                  ),
                ]),
              ),
            ),

          // ── Pages ────────────────────────────────────────────────────────
          Expanded(
            child: PageView(
              controller: _pageCtrl,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                // BUG 2 FIX: _Page2 is now StatefulWidget — no _error passed to Page1
                _Page1(
                  form: _form1,
                  nameCtrl: _nameCtrl, emailCtrl: _emailCtrl,
                  passCtrl: _passCtrl, confirmCtrl: _confirmCtrl,
                  obscurePass: _obscurePass, obscureConfirm: _obscureConfirm,
                  onTogglePass:    () => setState(() => _obscurePass    = !_obscurePass),
                  onToggleConfirm: () => setState(() => _obscureConfirm = !_obscureConfirm),
                ),
                _Page2(
                  form: _form2,
                  weightCtrl: _weightCtrl, heightCtrl: _heightCtrl,
                  ageCtrl: _ageCtrl,       targetCtrl: _targetCtrl,
                  gender: _gender,          activityLevel: _activityLevel,
                  onGenderChanged:   (g) => setState(() => _gender        = g),
                  onActivityChanged: (a) => setState(() => _activityLevel = a),
                ),
                _Page3(
                  goals: _goals,
                  selectedGoal: _goal,
                  onGoalChanged: (g) => setState(() => _goal = g),
                ),
              ],
            ),
          ),

          // ── Bottom button ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: PrimaryButton(
              label: _page < 2 ? 'Continue' : 'Create Account',
              loading: _loading,
              onTap: _nextPage,
            ),
          ),
          if (_page == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Text('Already have an account? ',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Text('Sign In',
                      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 14)),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

// ── Page 1: Account credentials ───────────────────────────────────────────────
class _Page1 extends StatelessWidget {
  final GlobalKey<FormState> form;
  final TextEditingController nameCtrl, emailCtrl, passCtrl, confirmCtrl;
  final bool obscurePass, obscureConfirm;
  final VoidCallback onTogglePass, onToggleConfirm;

  const _Page1({
    required this.form,
    required this.nameCtrl, required this.emailCtrl,
    required this.passCtrl, required this.confirmCtrl,
    required this.obscurePass, required this.obscureConfirm,
    required this.onTogglePass, required this.onToggleConfirm,
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Form(
      key: form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Account Details',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        const Text('Create your login credentials',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const SizedBox(height: 20),

        const FieldLabel(label: 'Full Name'),
        const SizedBox(height: 8),
        AppTextField(
          controller: nameCtrl, hint: 'Alex Johnson', icon: Icons.person_outline_rounded,
          validator: (v) => (v?.isEmpty ?? true) ? 'Required' : null,
        ),
        const SizedBox(height: 14),

        const FieldLabel(label: 'Email'),
        const SizedBox(height: 8),
        AppTextField(
          controller: emailCtrl, hint: 'you@example.com',
          icon: Icons.email_outlined, keyboardType: TextInputType.emailAddress,
          validator: (v) {
            if (v?.isEmpty ?? true) return 'Required';
            if (!v!.contains('@')) return 'Invalid email';
            return null;
          },
        ),
        const SizedBox(height: 14),

        const FieldLabel(label: 'Password'),
        const SizedBox(height: 8),
        AppTextField(
          controller: passCtrl, hint: '••••••••',
          icon: Icons.lock_outline_rounded, obscure: obscurePass,
          suffix: IconButton(
            icon: Icon(obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: AppColors.textSecondary, size: 20),
            onPressed: onTogglePass,
          ),
          validator: (v) {
            if (v?.isEmpty ?? true) return 'Required';
            if (v!.length < 6) return 'Min 6 characters';
            return null;
          },
        ),
        const SizedBox(height: 14),

        const FieldLabel(label: 'Confirm Password'),
        const SizedBox(height: 8),
        AppTextField(
          controller: confirmCtrl, hint: '••••••••',
          icon: Icons.lock_outline_rounded, obscure: obscureConfirm,
          suffix: IconButton(
            icon: Icon(obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: AppColors.textSecondary, size: 20),
            onPressed: onToggleConfirm,
          ),
          validator: (v) => v != passCtrl.text ? 'Passwords do not match' : null,
        ),
        const SizedBox(height: 20),
      ]),
    ),
  );
}

// ── Page 2: Body stats + activity — BUG 2 FIX: StatefulWidget ────────────────
class _Page2 extends StatefulWidget {
  final GlobalKey<FormState> form;
  final TextEditingController weightCtrl, heightCtrl, ageCtrl, targetCtrl;
  final String gender, activityLevel;
  final ValueChanged<String> onGenderChanged, onActivityChanged;

  const _Page2({
    required this.form,
    required this.weightCtrl, required this.heightCtrl,
    required this.ageCtrl,    required this.targetCtrl,
    required this.gender,     required this.activityLevel,
    required this.onGenderChanged, required this.onActivityChanged,
  });

  @override State<_Page2> createState() => _Page2State();
}

class _Page2State extends State<_Page2> {
  static const _activities = [
    {'value': 'Sedentary',  'label': 'Sedentary',    'desc': 'Little or no exercise'},
    {'value': 'Light',      'label': 'Light',         'desc': '1-3 days/week'},
    {'value': 'Moderate',   'label': 'Moderate',      'desc': '3-5 days/week'},
    {'value': 'Active',     'label': 'Active',        'desc': '6-7 days/week'},
    {'value': 'VeryActive', 'label': 'Very Active',   'desc': 'Twice daily'},
  ];

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Form(
      key: widget.form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Body & Activity',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 4),
        const Text('Help us calculate your needs',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const SizedBox(height: 20),

        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const FieldLabel(label: 'Weight (kg)'), const SizedBox(height: 8),
            AppTextField(controller: widget.weightCtrl, hint: '70',
                icon: Icons.monitor_weight_outlined, keyboardType: TextInputType.number),
          ])),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const FieldLabel(label: 'Height (cm)'), const SizedBox(height: 8),
            AppTextField(controller: widget.heightCtrl, hint: '175',
                icon: Icons.height_rounded, keyboardType: TextInputType.number),
          ])),
        ]),
        const SizedBox(height: 14),

        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const FieldLabel(label: 'Age'), const SizedBox(height: 8),
            AppTextField(controller: widget.ageCtrl, hint: '25',
                icon: Icons.cake_outlined, keyboardType: TextInputType.number),
          ])),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const FieldLabel(label: 'Target Weight (kg)'), const SizedBox(height: 8),
            AppTextField(controller: widget.targetCtrl, hint: '65',
                icon: Icons.flag_rounded, keyboardType: TextInputType.number),
          ])),
        ]),
        const SizedBox(height: 16),

        // Gender
        const FieldLabel(label: 'Gender'), const SizedBox(height: 8),
        Row(
          children: ['Male', 'Female'].map((g) => Expanded(child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => widget.onGenderChanged(g),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: widget.gender == g ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  widget.gender == g ? '${g == 'Male' ? '♂️' : '♀️'} $g' : g,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: widget.gender == g ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ))).toList(),
        ),
        const SizedBox(height: 16),

        // Activity level
        const FieldLabel(label: 'Activity Level'), const SizedBox(height: 8),
        ..._activities.map((a) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GestureDetector(
            onTap: () => widget.onActivityChanged(a['value']!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: widget.activityLevel == a['value']
                    ? AppColors.primary.withOpacity(.08)
                    : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: widget.activityLevel == a['value']
                      ? AppColors.primary
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a['label']!,
                      style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14,
                        color: widget.activityLevel == a['value']
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      )),
                  Text(a['desc']!,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ])),
                if (widget.activityLevel == a['value'])
                  const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 18),
              ]),
            ),
          ),
        )),
        const SizedBox(height: 8),
      ]),
    ),
  );
}

// ── Page 3: Goal selection ─────────────────────────────────────────────────────
class _Page3 extends StatelessWidget {
  final List<Map<String, String>> goals;
  final String selectedGoal;
  final ValueChanged<String> onGoalChanged;

  const _Page3({
    required this.goals,
    required this.selectedGoal,
    required this.onGoalChanged,
  });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Your Goal',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      const SizedBox(height: 4),
      const Text("We'll personalize your calorie targets",
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
      const SizedBox(height: 20),
      ...goals.map((g) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GestureDetector(
          onTap: () => onGoalChanged(g['value']!),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: selectedGoal == g['value']
                  ? AppUtils.goalColor(g['value']).withOpacity(.1)
                  : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selectedGoal == g['value']
                    ? AppUtils.goalColor(g['value'])
                    : Colors.transparent,
                width: 2,
              ),
            ),
            child: Row(children: [
              Text(g['icon']!, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(g['label']!,
                    style: TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16,
                      color: selectedGoal == g['value']
                          ? AppUtils.goalColor(g['value'])
                          : AppColors.textPrimary,
                    )),
                Text(g['desc']!,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ])),
              if (selectedGoal == g['value'])
                Icon(Icons.check_circle_rounded,
                    color: AppUtils.goalColor(g['value']), size: 22),
            ]),
          ),
        ),
      )),
    ]),
  );
}
