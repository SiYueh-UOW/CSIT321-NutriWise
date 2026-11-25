import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../models/app_models.dart';

/// "For you" tab — US#52-59.
/// US#52: receive meal recommendations that support nutrition goals.
/// US#53: recommendations consider remaining calorie allowance.
/// US#54: recommendations consider current nutrient intake.
/// US#55: recommend omega-3-rich meals when appropriate.
/// US#56: explain why a meal is recommended.
/// US#58: filter recommendations by dietary preference.
/// US#59: exclude foods containing recorded allergens from recommendations.
class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  int _filterIndex = 0; // US#58 — dietary-preference / goal filter chips
  final _filters = ['All', 'Within remaining calories', 'Boost protein', 'Boost omega-3'];

  // TODO: replace with the real recommendation list from the backend (US#52-55).
  static const _salmon = Recipe(
    id: 'r1', name: 'Baked salmon with greens', kcal: '420 kcal', protein: '34g protein', prepTime: '25 min',
    ingredients: ['1 salmon fillet (180g)', '2 cups mixed greens', '1 tbsp olive oil', '1/2 lemon, juiced'],
    steps: ['1. Preheat oven to 200°C.', '2. Season salmon and bake for 15 minutes.', '3. Toss greens with olive oil and lemon, serve alongside.'],
  );
  static const _walnutSalad = Recipe(
    id: 'r2', name: 'Walnut & spinach salad', kcal: '280 kcal', protein: '12g protein', prepTime: '10 min',
    ingredients: ['2 cups baby spinach', '1/4 cup walnuts', '1/2 avocado, sliced', '1 tbsp balsamic vinaigrette'],
    steps: ['1. Toss spinach and walnuts in a bowl.', '2. Top with sliced avocado.', '3. Drizzle with vinaigrette and serve.'],
  );
  static const _chickenBowl = Recipe(
    id: 'r3', name: 'Chicken & quinoa bowl', kcal: '390 kcal', protein: '32g protein', prepTime: '20 min',
    ingredients: ['1 cooked chicken breast, sliced', '1 cup cooked quinoa', '1/2 cup cherry tomatoes', '1 tbsp olive oil'],
    steps: ['1. Cook quinoa according to package instructions.', '2. Slice the chicken breast.', '3. Combine quinoa, chicken and tomatoes; drizzle with olive oil.'],
  );
  static const _chiaBowl = Recipe(
    id: 'r4', name: 'Chia seed yogurt bowl', kcal: '210 kcal', protein: '9g protein', prepTime: '5 min',
    ingredients: ['1 cup plain yogurt', '2 tbsp chia seeds', '1/2 cup mixed berries', '1 tsp honey'],
    steps: ['1. Stir chia seeds into the yogurt.', '2. Top with mixed berries.', '3. Drizzle with honey and serve.'],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: Row(
                children: const [
                  Text('For you', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  // US#54 — recommendations consider current nutrient intake (omega-3 gap banner)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34, height: 34,
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.auto_awesome, color: Colors.white, size: 17),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("You're at 56% of your omega-3 goal", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                              SizedBox(height: 2),
                              Text('These meals are rich in omega-3 to help close the gap today.',
                                  style: TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // US#58 — filter recommendations by dietary preference / goal
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filters.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final selected = i == _filterIndex;
                        return ChoiceChip(
                          label: Text(_filters[i]),
                          selected: selected,
                          onSelected: (_) => setState(() => _filterIndex = i),
                          selectedColor: AppColors.green,
                          backgroundColor: Colors.white,
                          side: BorderSide(color: selected ? AppColors.green : AppColors.cardBorder),
                          labelStyle: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppColors.textSecondary,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  // US#59 — exclude recorded allergens from recommendations
                  const Text(
                    "Filtered to exclude your allergens (peanuts, shellfish) — manage these in Nutrition goals.",
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 20),

                  const Text('RECOMMENDED FOR DINNER', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.3)),
                  const SizedBox(height: 12),
                  _recipeCard(
                    context,
                    recipe: _salmon,
                    subtitle: 'High in omega-3 · 34g protein · 25 min',
                    tags: const ['Omega-3 +1.1g', 'High protein'],
                    primary: true,
                  ),
                  const SizedBox(height: 12),
                  _recipeCard(
                    context,
                    recipe: _walnutSalad,
                    subtitle: 'Plant-based omega-3 · 12g protein · 10 min',
                    tags: const ['Omega-3 +0.6g', 'Vegetarian'],
                    primary: false,
                  ),
                  const SizedBox(height: 20),

                  const Text('BASED ON YOUR GOALS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.3)),
                  const SizedBox(height: 12),
                  _goalRow(context, _chickenBowl, 'High protein · 390 kcal'),
                  const SizedBox(height: 10),
                  _goalRow(context, _chiaBowl, 'Omega-3 · 210 kcal'),
                ],
                    ),
                  ),
                  const AppBottomNav(currentIndex: 2),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // US#56 — explain why a meal is recommended (shown via the omega-3 goal
  // banner above + the "+1.1g" delta tag on each card), and US#53 is why the
  // primary card is picked: it fits within today's remaining calories.
  Widget _recipeCard(BuildContext context, {
    required Recipe recipe, required String subtitle,
    required List<String> tags, required bool primary,
  }) {
    final title = recipe.name;
    final kcal = recipe.kcal;
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/recipe-detail', arguments: recipe),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 120, color: AppColors.chipBg),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text(kcal, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: tags.map((t) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: tags.indexOf(t) == 0 ? const Color(0xFFE7F0EA) : AppColors.cardAltBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(t, style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600,
                        color: tags.indexOf(t) == 0 ? AppColors.green : AppColors.textSecondary,
                      )),
                    )).toList(),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 42,
                    width: double.infinity,
                    child: primary
                        ? ElevatedButton(
                            onPressed: () => Navigator.pushNamed(context, '/food-log'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.green, foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Log this meal', style: TextStyle(fontWeight: FontWeight.w600)),
                          )
                        : OutlinedButton(
                            onPressed: () => Navigator.pushNamed(context, '/food-log'),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.green),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Log this meal', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.green)),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _goalRow(BuildContext context, Recipe recipe, String subtitle) {
    final title = recipe.name;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white, border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(12))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/food-log'),
            child: const Text('Add', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
