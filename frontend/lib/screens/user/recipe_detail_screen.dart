import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/food.dart';
import '../../models/recipe.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';

class RecipeDetailArgs {
  final String recipeId;
  final List<String> reasons; // filled when opened from Meal ideas (US#56)
  const RecipeDetailArgs({required this.recipeId, this.reasons = const []});
}

/// US#57 ingredients + nutrition, #56 why recommended, #65 save,
/// #66 add to food log, #63 edit and #64 delete (own recipes only).
class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key});

  Future<void> _addToLog(BuildContext context, Recipe r) async {
    final servings = TextEditingController(text: '1');
    var meal = defaultMealForNow();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add to food log'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: servings,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: fieldDecoration('1', suffix: 'serving(s)'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: Meal.values
                    .map((m) => ChoiceChip(
                          label: Text(m.label),
                          selected: meal == m,
                          selectedColor: AppColors.chipBg,
                          onSelected: (_) => setLocal(() => meal = m),
                        ))
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      ),
    );
    final n = double.tryParse(servings.text);
    if (ok == true && n != null && n > 0 && context.mounted) {
      context.read<AppState>().logRecipe(r, n, meal);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${r.name} added to your log')));
      Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
    }
  }

  Future<void> _confirmDelete(BuildContext context, Recipe r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete recipe?'),
        content: Text('Remove "${r.name}" permanently?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.orange)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      Navigator.pop(context);
      context.read<AppState>().deleteRecipe(r.id);
    }
  }

  Widget _stat(String label, String value) => Expanded(
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.greenDark)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as RecipeDetailArgs;
    final s = context.watch<AppState>();
    final r = s.recipeById(args.recipeId);
    if (r == null) {
      return Scaffold(backgroundColor: AppColors.background, appBar: appBarFor('Recipe'));
    }
    final saved = s.savedRecipeIds.contains(r.id);
    final warn = r.allergens.intersection(s.goals.allergies);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Recipe'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(r.name, style: AppTextStyles.heading.copyWith(fontSize: 22)),
          const SizedBox(height: 4),
          Text('Makes ${r.servings} serving(s). Values below are per serving.',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 14),
          if (warn.isNotEmpty) ...[
            AppCard(
              child: Text('Contains your allergen(s): ${warn.join(', ')}',
                  style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
            const SizedBox(height: 12),
          ],
          if (args.reasons.isNotEmpty) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Why this is recommended',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  for (final reason in args.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• $reason',
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          AppCard(
            child: Row(
              children: [
                _stat('kcal', r.kcal.toStringAsFixed(0)),
                _stat('protein', '${r.protein.toStringAsFixed(0)} g'),
                _stat('omega-3', '${r.omega3.toStringAsFixed(1)} g'),
                _stat('omega-6', '${r.omega6.toStringAsFixed(1)} g'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ingredients', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                for (final ing in r.ingredients)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(ing.food.name, style: const TextStyle(fontSize: 13))),
                        Text('${ing.grams.toStringAsFixed(0)} g',
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (r.diets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: r.diets
                  .map((d) => Chip(
                        label: Text(d, style: const TextStyle(fontSize: 11)),
                        backgroundColor: AppColors.chipBg,
                        side: BorderSide.none,
                        visualDensity: VisualDensity.compact,
                      ))
                  .toList(),
            ),
          ],
          const SizedBox(height: 20),
          ElevatedButton.icon(
            style: primaryButtonStyle(),
            onPressed: () => _addToLog(context, r),
            icon: const Icon(Icons.add),
            label: const Text('Add to food log', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => context.read<AppState>().toggleSavedRecipe(r.id),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              side: const BorderSide(color: AppColors.cardBorder),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: Icon(saved ? Icons.favorite : Icons.favorite_border, color: AppColors.orange),
            label: Text(saved ? 'Saved' : 'Save recipe',
                style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          ),
          if (r.isMine) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/recipe-edit', arguments: r),
                    child: const Text('Edit', style: TextStyle(color: AppColors.green)),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => _confirmDelete(context, r),
                    child: const Text('Delete', style: TextStyle(color: AppColors.orange)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
