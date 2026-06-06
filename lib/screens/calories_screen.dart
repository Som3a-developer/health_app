import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/shared_widgets.dart';
import 'add_meal_screen.dart';

class CaloriesScreen extends StatefulWidget {
  const CaloriesScreen({super.key});
  @override State<CaloriesScreen> createState() => _CaloriesScreenState();
}

class _CaloriesScreenState extends State<CaloriesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) =>
        context.read<AppProvider>().loadMeals());
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, p, _) {
      final s = p.summary;
      final consumed = s?.totalCaloriesConsumed ?? 0;
      final goal = s?.dailyCalorieGoal ?? 2000;
      final remaining = s?.remainingCalories ?? goal;
      final progress = s?.calorieProgress ?? 0.0;

      return Scaffold(
        backgroundColor: AppColors.background,
        body: RefreshIndicator(
          onRefresh: p.loadMeals,
          color: AppColors.primary,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Track your intake',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                          const Text('Calories', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                        ]),
                        _AddButton(onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const AddMealScreen()))
                            .then((_) => p.loadMeals())),
                      ]),
                      const SizedBox(height: 20),

                      // Donut card
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                        child: Column(children: [
                          CircularProgressWidget(
                            progress: progress,
                            centerText: AppUtils.commas(consumed),
                            subText: 'Consumed\nKcal',
                            color: AppColors.caloriesColor,
                            size: 160, strokeWidth: 14,
                          ),
                          const SizedBox(height: 20),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                            _MacroStat(label: 'Goal', value: AppUtils.commas(goal), color: AppColors.textPrimary),
                            _Divider(),
                            _MacroStat(label: 'Consumed', value: AppUtils.commas(consumed), color: AppColors.caloriesColor),
                            _Divider(),
                            _MacroStat(label: 'Remaining', value: AppUtils.commas(remaining), color: AppColors.primary),
                          ]),
                        ]),
                      ),
                      const SizedBox(height: 16),

                      // Macros
                      _MacrosCard(meals: p.meals),
                      const SizedBox(height: 20),

                      // Meals
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        const Text("Today's Meals", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        Text('${p.meals.length} items', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ]),
                      const SizedBox(height: 12),

                      if (p.loadingMeals && p.meals.isEmpty)
                        const Center(child: CircularProgressIndicator(color: AppColors.primary))
                      else if (p.meals.isEmpty)
                        _EmptyMeals(onAdd: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const AddMealScreen()))
                            .then((_) => p.loadMeals()))
                      else
                        ...p.meals.map((m) => _MealCard(
                          meal: m,
                          onDelete: () => p.deleteMeal(m.id!),
                        )),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({required this.onTap});
  @override Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 44, height: 44,
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(14)),
      child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
    ),
  );
}

class _MacroStat extends StatelessWidget {
  final String label, value; final Color color;
  const _MacroStat({required this.label, required this.value, required this.color});
  @override Widget build(BuildContext context) => Column(children: [
    Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: color)),
    Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
  ]);
}

class _Divider extends StatelessWidget {
  @override Widget build(BuildContext context) =>
      Container(height: 30, width: 1, color: AppColors.progressBackground);
}

class _MacrosCard extends StatelessWidget {
  final List<dynamic> meals;
  const _MacrosCard({required this.meals});
  @override Widget build(BuildContext context) {
    double carbs = 0, protein = 0, fat = 0;
    for (final m in meals) {
      carbs += m.carbs ?? 0;
      protein += m.protein ?? 0;
      fat += m.fats ?? 0;
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Macronutrients', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
        const SizedBox(height: 16),
        Row(children: [
          _MacroBar(name: 'Carbs', grams: carbs, max: 300, color: AppColors.primary),
          const SizedBox(width: 12),
          _MacroBar(name: 'Protein', grams: protein, max: 150, color: AppColors.caloriesColor),
          const SizedBox(width: 12),
          _MacroBar(name: 'Fat', grams: fat, max: 80, color: AppColors.activityColor),
        ]),
      ]),
    );
  }
}

class _MacroBar extends StatelessWidget {
  final String name; final double grams; final int max; final Color color;
  const _MacroBar({required this.name, required this.grams, required this.max, required this.color});
  @override Widget build(BuildContext context) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    RichText(text: TextSpan(
      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      children: [
        TextSpan(text: name),
        TextSpan(text: ' ${grams.toInt()}g', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ],
    )),
    const SizedBox(height: 6),
    ClipRRect(borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: (grams / max).clamp(0.0, 1.0), minHeight: 8,
        backgroundColor: AppColors.progressBackground,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      )),
  ]));
}

class _MealCard extends StatelessWidget {
  final dynamic meal;
  final VoidCallback onDelete;
  const _MealCard({required this.meal, required this.onDelete});

  IconData _icon() => switch (meal.mealType?.toLowerCase()) {
    'breakfast' => Icons.coffee_rounded,
    'lunch' => Icons.restaurant_rounded,
    'dinner' => Icons.dinner_dining_rounded,
    _ => Icons.fastfood_rounded,
  };
  Color _iconBg() => switch (meal.mealType?.toLowerCase()) {
    'breakfast' => const Color(0xFFFFF0E6),
    'lunch' => const Color(0xFFE3F2FD),
    'dinner' => const Color(0xFFF3E5F5),
    _ => const Color(0xFFE8F5E9),
  };

  @override Widget build(BuildContext context) => Dismissible(
    key: Key('meal-${meal.id}'),
    direction: DismissDirection.endToStart,
    background: Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.red.shade400, borderRadius: BorderRadius.circular(18)),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      child: const Icon(Icons.delete_rounded, color: Colors.white),
    ),
    confirmDismiss: (_) async {
      if (meal.id == null) return false;
      return await showDialog<bool>(context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Delete meal?'), content: Text('Remove "${meal.name}"?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete', style: TextStyle(color: Colors.red))),
          ],
        ),
      );
    },
    onDismissed: (_) => onDelete(),
    child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: _iconBg(), borderRadius: BorderRadius.circular(12)),
          child: Icon(_icon(), color: AppColors.caloriesColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(meal.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.textPrimary)),
          Text('${meal.mealType ?? 'Meal'} • ${meal.time ?? ''}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${meal.calories.toInt()} Kcal',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
          if (meal.protein != null)
            Text('P:${meal.protein?.toInt()}g C:${meal.carbs?.toInt()}g F:${meal.fats?.toInt()}g',
                style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
        ]),
      ]),
    ),
  );
}

class _EmptyMeals extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyMeals({required this.onAdd});
  @override Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(32),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
    child: Column(children: [
      const Icon(Icons.restaurant_menu_rounded, size: 48, color: AppColors.textSecondary),
      const SizedBox(height: 12),
      const Text('No meals logged today', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      const SizedBox(height: 4),
      const Text('Add your first meal to start tracking', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
      const SizedBox(height: 16),
      ElevatedButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Add Meal'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary, foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
      ),
    ]),
  );
}
