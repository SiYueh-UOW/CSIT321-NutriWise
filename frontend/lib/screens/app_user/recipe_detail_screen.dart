import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// US#57 — view a recommended recipe's ingredients and nutritional info.
/// US#65 — save a recipe, to access it again later.
/// US#66 — add a saved recipe directly to the food log.
/// Also the entry point for editing (US#63, via the pencil icon) and
/// deleting (US#64, via "Delete this recipe" below) the recipe.
///
/// Expects a [Recipe] passed as the route argument from wherever the user
/// tapped a recipe (recipe search/My recipes, recommendations, etc.).
class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key});

  static const _fallback = Recipe(
    id: 'r1',
    name: 'Baked salmon with greens',
    kcal: '420 kcal',
    protein: '34g protein',
    prepTime: '25 min',
    ingredients: [
      '1 salmon fillet (180g)',
      '2 cups mixed greens',
      '1 tbsp olive oil',
      '1/2 lemon, juiced',
    ],
    steps: [
      '1. Preheat oven to 200°C.',
      '2. Season salmon and bake for 15 minutes.',
      '3. Toss greens with olive oil and lemon, serve alongside.',
    ],
  );

  @override
  Widget build(BuildContext context) {
    final recipe = ModalRoute.of(context)?.settings.arguments as Recipe? ?? _fallback;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new, size: 16),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  // US#63 — edit a saved recipe (opens pre-filled).
                  IconButton(
                    onPressed: () => Navigator.pushNamed(context, '/recipe-edit', arguments: recipe),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.cardBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 160, margin: const EdgeInsets.fromLTRB(0, 12, 0, 0), color: AppColors.chipBg),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  Text(recipe.name, style: const TextStyle(fontFamily: 'Fraunces', fontSize: 22, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('${recipe.kcal} · ${recipe.protein} · ${recipe.prepTime}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),

                  // US#56 — explain why a meal is recommended.
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(14)),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.white, size: 16),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Recommended because you're at 56% of your omega-3 goal today — this recipe adds +1.1g omega-3 and fits within your remaining calories.",
                            style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // US#57 — nutritional information.
                  Wrap(
                    spacing: 8, runSpacing: 8,
                    children: const [
                      _Tag('Omega-3 +1.1g', isPrimary: true),
                      _Tag('High protein'),
                      _Tag('No shellfish · no peanuts'),
                    ],
                  ),
                  const SizedBox(height: 20),

                  const Text('INGREDIENTS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.3)),
                  const SizedBox(height: 10),
                  _card(recipe.ingredients),
                  const SizedBox(height: 18),

                  const Text('STEPS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.3)),
                  const SizedBox(height: 10),
                  _card(recipe.steps),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: () {
                              // US#65 — save a recipe, to access it again later.
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Recipe saved.')),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.green),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Save recipe', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.green)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              // US#66 — add a saved recipe directly to the food log.
                              Navigator.pushNamed(context, '/food-log');
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.green, foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text("Add to today's log", style: TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // US#64 — delete a saved recipe (confirm step, not instant).
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pushNamed(context, '/recipe-delete', arguments: recipe),
                      child: const Text('Delete this recipe', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.orange)),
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

  Widget _card(List<String> lines) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: List.generate(lines.length, (i) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              border: i < lines.length - 1 ? const Border(bottom: BorderSide(color: AppColors.cardBorder, width: 0.6)) : null,
            ),
            width: double.infinity,
            child: Text(lines[i], style: const TextStyle(fontSize: 14)),
          );
        }),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final bool isPrimary;
  const _Tag(this.label, {this.isPrimary = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isPrimary ? const Color(0xFFE7F0EA) : AppColors.cardAltBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: TextStyle(
        fontSize: 11, fontWeight: FontWeight.w600,
        color: isPrimary ? AppColors.green : AppColors.textSecondary,
      )),
    );
  }
}
