import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/form_widgets.dart';

class AddMealScreen extends StatefulWidget {
  const AddMealScreen({super.key});
  @override State<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends State<AddMealScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _calCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _fatsCtrl = TextEditingController();
  final _servingCtrl = TextEditingController(text: '100');

  String _mealType = 'Breakfast';
  bool _loading = false;
  bool _scanLoading = false;
  String? _error;

  final List<String> _mealTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

  @override
  void dispose() {
    for (final c in [_nameCtrl, _calCtrl, _proteinCtrl, _carbsCtrl, _fatsCtrl, _servingCtrl]) c.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _lookupBarcode(String barcode) async {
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
        };
      }
    } catch (_) {}
    return null;
  }

  void _fillFromBarcode(Map<String, dynamic> data) {
    final serving = double.tryParse(_servingCtrl.text) ?? 100;
    final f = serving / 100;
    setState(() {
      _nameCtrl.text = data['name'] ?? '';
      _calCtrl.text = ((data['calories'] as double) * f).toStringAsFixed(0);
      _proteinCtrl.text = ((data['protein'] as double) * f).toStringAsFixed(1);
      _carbsCtrl.text = ((data['carbs'] as double) * f).toStringAsFixed(1);
      _fatsCtrl.text = ((data['fats'] as double) * f).toStringAsFixed(1);
    });
  }

  Future<void> _scanBarcode() async {
    final ctrl = TextEditingController();
    final barcode = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Enter Barcode', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Enter barcode from the product packaging', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl, keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'e.g. 5000159484695', filled: true, fillColor: AppColors.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, elevation: 0),
            child: const Text('Lookup'),
          ),
        ],
      ),
    );
    if (barcode == null || barcode.isEmpty) return;
    setState(() => _scanLoading = true);
    final result = await _lookupBarcode(barcode);
    if (mounted) {
      setState(() => _scanLoading = false);
      if (result != null) {
        _fillFromBarcode(result);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Found: ${result['name']}'),
          backgroundColor: AppColors.primary, behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text('Product not found. Enter details manually.'),
          backgroundColor: Colors.orange, behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    final ok = await context.read<AppProvider>().addMeal({
      'mealName': _nameCtrl.text.trim(),
      'calories': double.tryParse(_calCtrl.text) ?? 0,
      'protein': double.tryParse(_proteinCtrl.text),
      'carbs': double.tryParse(_carbsCtrl.text),
      'fats': double.tryParse(_fatsCtrl.text),
      'mealType': _mealType,
      'mealDate': AppUtils.todayStr(),
      'mealTime': AppUtils.timeNow(),
    });
    if (mounted) {
      if (ok) Navigator.pop(context);
      else setState(() { _error = 'Failed to add meal. Try again.'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 16),
              Row(children: [
                _BackBtn(),
                const SizedBox(width: 12),
                const Text('Add Meal', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              ]),
              const SizedBox(height: 24),

              // Barcode
              GestureDetector(
                onTap: _scanLoading ? null : _scanBarcode,
                child: Container(
                  width: double.infinity, padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary.withOpacity(.3)),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    if (_scanLoading)
                      const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
                    else
                      const Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Text(_scanLoading ? 'Looking up...' : 'Scan / Enter Barcode',
                        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 15)),
                  ]),
                ),
              ),
              const SizedBox(height: 20),

              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                  child: Text(_error!, style: TextStyle(color: Colors.red.shade700, fontSize: 13)),
                ),
                const SizedBox(height: 12),
              ],

              const FieldLabel(label: 'Meal Type'),
              const SizedBox(height: 10),
              Row(children: _mealTypes.map((t) => Expanded(child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () => setState(() => _mealType = t),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _mealType == t ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(t, textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                            color: _mealType == t ? Colors.white : AppColors.textSecondary)),
                  ),
                ),
              ))).toList()),
              const SizedBox(height: 16),

              const FieldLabel(label: 'Food Name'),
              const SizedBox(height: 8),
              AppTextField(controller: _nameCtrl, hint: 'e.g. Grilled Chicken', icon: Icons.fastfood_rounded,
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : null),
              const SizedBox(height: 14),

              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const FieldLabel(label: 'Serving (g)'),
                  const SizedBox(height: 8),
                  AppTextField(controller: _servingCtrl, hint: '100', icon: Icons.scale_rounded, keyboardType: TextInputType.number),
                ])),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const FieldLabel(label: 'Calories'),
                  const SizedBox(height: 8),
                  AppTextField(controller: _calCtrl, hint: '0 Kcal', icon: Icons.local_fire_department_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null),
                ])),
              ]),
              const SizedBox(height: 14),

              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const FieldLabel(label: 'Protein (g)'),
                  const SizedBox(height: 8),
                  AppTextField(controller: _proteinCtrl, hint: '0', icon: Icons.egg_outlined, keyboardType: TextInputType.number),
                ])),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const FieldLabel(label: 'Carbs (g)'),
                  const SizedBox(height: 8),
                  AppTextField(controller: _carbsCtrl, hint: '0', icon: Icons.grain_rounded, keyboardType: TextInputType.number),
                ])),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const FieldLabel(label: 'Fat (g)'),
                  const SizedBox(height: 8),
                  AppTextField(controller: _fatsCtrl, hint: '0', icon: Icons.water_drop_outlined, keyboardType: TextInputType.number),
                ])),
              ]),
              const SizedBox(height: 32),
              PrimaryButton(label: 'Add Meal', loading: _loading, onTap: _submit),
              const SizedBox(height: 32),
            ]),
          ),
        ),
      ),
    );
  }
}

class _BackBtn extends StatelessWidget {
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.pop(context),
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textPrimary),
    ),
  );
}
