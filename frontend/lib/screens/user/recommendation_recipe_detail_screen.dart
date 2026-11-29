import 'package:flutter/material.dart';

import '../../services/recommendations_service.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/recipe_log_action.dart';

/// Read-only details for recipes provided by the recommendations API.
/// The older RecipeDetailScreen still uses demo state and is left unchanged.
class RecommendationRecipeDetailScreen extends StatelessWidget {
  final RecommendedRecipe recipe;

  const RecommendationRecipeDetailScreen({super.key, required this.recipe});

  Widget _stat(String label, String value) => Expanded(
        child: Column(
          children: [
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.greenDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );

  String _nutrient(double? value) =>
      value == null ? 'Unknown' : '${value.toStringAsFixed(2)} g';

  String _quantity(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Recipe'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            recipe.name,
            style: AppTextStyles.heading.copyWith(fontSize: 22),
          ),
          const SizedBox(height: 4),
          Text(
            'Makes ${recipe.servings} serving(s). Nutrition is per serving.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          if (recipe.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(recipe.description),
          ],
          const SizedBox(height: 14),
          AppCard(
            child: Text(
              recipe.allergenReviewStatus == 'VERIFIED'
                  ? 'Allergen review completed. Always check ingredients '
                      'and cross-contact risks for your own needs.'
                  : 'Allergen information has not been verified. Do not '
                      'assume this recipe is safe for food allergies.',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          if (recipe.reasons.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Why this is recommended',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  for (final reason in recipe.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $reason',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          AppCard(
            child: Row(
              children: [
                _stat('kcal', recipe.caloriesKcal.toStringAsFixed(0)),
                _stat('protein', '${recipe.proteinG.toStringAsFixed(1)} g'),
                _stat('omega-3', _nutrient(recipe.omega3G)),
                _stat('omega-6', _nutrient(recipe.omega6G)),
              ],
            ),
          ),
          if (recipe.customNutrients.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Additional nutrients per serving',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  for (final nutrient in recipe.customNutrients)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text(nutrient.name,
                            style: const TextStyle(fontSize: 12))),
                          Text(nutrient.amount == null
                              ? 'Unknown (${nutrient.recordedIngredients}/${nutrient.totalIngredients} ingredients)'
                              : '${nutrient.amountLabel} ${nutrient.unit}',
                            style: const TextStyle(fontSize: 12,
                              color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  const Text('Estimates use the current food catalogue. '
                      'Missing ingredient values are not assumed to be zero.',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ingredients (for the whole recipe)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                for (final ingredient in recipe.ingredients)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            ingredient.foodName,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          '${_quantity(ingredient.quantity)} ${ingredient.unit}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (recipe.instructions.isNotEmpty) ...[
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Instructions',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(recipe.instructions),
                ],
              ),
            ),
          ],
          if (recipe.diets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: recipe.diets
                  .map(
                    (diet) => Chip(
                      label: Text(diet),
                      backgroundColor: AppColors.chipBg,
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => showLogRecipeDialog(context,
                recipeId: recipe.recipeId, recipeName: recipe.name),
            icon: const Icon(Icons.add),
            label: const Text('Add to food diary'),
          ),
        ],
      ),
    );
  }
}
