import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';
import 'recipe_detail_screen.dart';

/// US#52-59 meal recommendations: respects remaining calories (#53),
/// current nutrient intake (#54), omega-3 (#55), shows reasons (#56),
/// leads to ingredients/nutrition (#57), diet filter (#58), allergen exclusion (#59).
class RecommendationsScreen extends StatelessWidget {
  const RecommendationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final recs = s.recommendations();
    final remaining = s.remainingKcal;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Meal ideas'),
      bottomNavigationBar: const UserBottomNav(currentIndex: 3),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    remaining > 0
                        ? '${remaining.toStringAsFixed(0)} kcal left today'
                        : 'Calorie goal reached for today',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.greenDark)),
                const SizedBox(height: 6),
                Text(
                    s.goals.diets.isEmpty
                        ? 'Diet filter: none set'
                        : 'Diet filter: ${s.goals.diets.join(', ')}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text(
                    s.goals.allergies.isEmpty
                        ? 'Allergens excluded: none set'
                        : 'Allergens excluded: ${s.goals.allergies.join(', ')}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/goals'),
                  child: const Text('Change in Goals & preferences',
                      style: TextStyle(fontSize: 12, color: AppColors.green, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (recs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Text(
                  remaining <= 0
                      ? 'You have used your calories for today.'
                      : 'No recipes match your preferences and remaining calories.\nTry adjusting your goals.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
                ),
              ),
            ),
          for (final rec in recs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => Navigator.pushNamed(context, '/recipe-detail',
                    arguments: RecipeDetailArgs(recipeId: rec.recipe.id, reasons: rec.reasons)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(rec.recipe.name,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        ),
                        if (rec.omega3Rich)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.chipBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('Omega-3 rich',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                        '${rec.recipe.kcal.toStringAsFixed(0)} kcal · ${rec.recipe.protein.toStringAsFixed(0)} g protein',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    const SizedBox(height: 8),
                    for (final reason in rec.reasons.take(2))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text('• $reason',
                            style: const TextStyle(fontSize: 12, height: 1.35)),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
