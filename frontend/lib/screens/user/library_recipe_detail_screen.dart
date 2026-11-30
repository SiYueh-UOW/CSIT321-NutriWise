import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/recipe_library_service.dart';
import '../../auth/auth_state.dart';
import 'recipe_edit_screen.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/recipe_log_action.dart';
import '../../widgets/app_message.dart';

/// MySQL recipe details. Edit/Delete are shown for the recipe's owner only.
/// Recipe logging is an explicit user action and stores a MySQL snapshot.
class LibraryRecipeDetailScreen extends StatelessWidget {
  final LibraryRecipe recipe;

  const LibraryRecipeDetailScreen({super.key, required this.recipe});

  Future<void> _edit(BuildContext context) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => RecipeEditScreen(initialRecipe: recipe),
    ));
    if (changed == true && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete recipe?'),
        content: Text('Delete "${recipe.name}" permanently? '
            'This also removes it from saved recipes.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      showErrorMessage(context, 'Please log in again.');
      return;
    }
    try {
      await RecipeLibraryService().deleteRecipe(token, recipe.recipeId);
      if (context.mounted) {
        showSuccessMessage(context, 'Recipe deleted.');
        Navigator.pop(context, true);
      }
    } catch (err) {
      if (context.mounted) {
        showErrorMessage(context, 'Delete failed: $err');
      }
    }
  }

  String _amount(double quantity, String unit) {
    final amount = quantity == quantity.roundToDouble()
        ? quantity.toStringAsFixed(0)
        : quantity.toStringAsFixed(1);
    return '$amount $unit'.trim();
  }

  Widget _nutrient(String name, String value) => Expanded(
        child: Column(
          children: [
            Text(value, style: const TextStyle(
              color: AppColors.greenDark, fontWeight: FontWeight.w700,
              fontSize: 17,
            )),
            const SizedBox(height: 4),
            Text(name, style: const TextStyle(
              fontSize: 11, color: AppColors.textSecondary,
            )),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Recipe'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(recipe.name, style: AppTextStyles.heading.copyWith(fontSize: 22)),
          const SizedBox(height: 6),
          Text('Makes ${recipe.servings} serving(s) · Nutrition is per serving.',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          if (recipe.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(recipe.description),
          ],
          const SizedBox(height: 14),
          AppCard(
            child: Text(
              recipe.allergenReviewStatus != 'VERIFIED'
                  ? 'Allergen information has not been verified. Do not assume this recipe is safe for food allergies.'
                  : 'Allergen review recorded. Always verify ingredients and cross-contact risks.',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ),
          if (recipe.isMine) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit my recipe'),
              )),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton.icon(
                onPressed: () => _delete(context),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete recipe'),
              )),
            ]),
          ],
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Nutrition per serving',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                Row(children: [
                  _nutrient('Calories', '${recipe.caloriesKcal.toStringAsFixed(0)} kcal'),
                  _nutrient('Protein', '${recipe.proteinG.toStringAsFixed(1)} g'),
                  _nutrient('Omega-3', recipe.omega3G == null
                      ? 'Unknown' : '${recipe.omega3G!.toStringAsFixed(2)} g'),
                  _nutrient('Omega-6', recipe.omega6G == null
                      ? 'Unknown' : '${recipe.omega6G!.toStringAsFixed(2)} g'),
                ]),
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
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  for (final nutrient in recipe.customNutrients)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Expanded(child: Text(nutrient.name,
                            style: const TextStyle(fontSize: 12))),
                        Text(nutrient.amount == null
                            ? 'Unknown (${nutrient.recordedIngredients}/${nutrient.totalIngredients} ingredients)'
                            : '${nutrient.amountLabel} ${nutrient.unit}',
                            style: const TextStyle(fontSize: 12,
                                color: AppColors.textSecondary)),
                      ]),
                    ),
                  const SizedBox(height: 6),
                  const Text('Based on current ingredient values; '
                      'missing measurements are unknown.',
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
                const Text('Ingredients (whole recipe)',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                for (final ingredient in recipe.ingredients)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Expanded(child: Text(ingredient.foodName,
                          style: const TextStyle(fontSize: 13))),
                      Text(_amount(ingredient.quantity, ingredient.unit),
                          style: const TextStyle(fontSize: 12,
                              color: AppColors.textSecondary)),
                    ]),
                  ),
                if (recipe.ingredients.isEmpty)
                  const Text('Ingredients have not been entered yet.'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Instructions',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Text(recipe.instructions.isEmpty
                    ? 'No instructions provided.' : recipe.instructions),
              ],
            ),
          ),
          if (recipe.diets.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Diet tags: ${recipe.diets.join(', ')}',
                style: const TextStyle(fontSize: 12,
                    color: AppColors.textSecondary)),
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
