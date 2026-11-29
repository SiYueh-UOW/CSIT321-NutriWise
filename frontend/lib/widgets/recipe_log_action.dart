import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_state.dart';
import '../services/recipe_log_service.dart';

class _RecipeLogChoice {
  final double servings;
  final String mealType;
  const _RecipeLogChoice(this.servings, this.mealType);
}

String _currentMeal() {
  final hour = DateTime.now().hour;
  if (hour < 11) return 'BREAKFAST';
  if (hour < 15) return 'LUNCH';
  if (hour < 21) return 'DINNER';
  return 'SNACK';
}

/// Shared by MySQL-backed Library and Meal Recommendation recipe detail pages.
/// Returns only after the REST call succeeds or displays a visible error.
Future<void> showLogRecipeDialog(
  BuildContext context, {
  required int recipeId,
  required String recipeName,
}) async {
  String servingText = '1';
  String mealType = _currentMeal();
  String? validationError;
  final choice = await showDialog<_RecipeLogChoice>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: const Text('Add recipe to diary'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(recipeName),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: '1',
              onChanged: (text) => servingText = text,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Servings eaten',
                hintText: '1',
                helperText: 'Enter 0.01 to 100 servings',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: mealType,
              decoration: const InputDecoration(labelText: 'Meal'),
              items: const [
                DropdownMenuItem(value: 'BREAKFAST', child: Text('Breakfast')),
                DropdownMenuItem(value: 'LUNCH', child: Text('Lunch')),
                DropdownMenuItem(value: 'DINNER', child: Text('Dinner')),
                DropdownMenuItem(value: 'SNACK', child: Text('Snack')),
              ],
              onChanged: (value) {
                if (value != null) setDialogState(() => mealType = value);
              },
            ),
            if (validationError != null) ...[
              const SizedBox(height: 10),
              Text(validationError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = servingText.trim();
              final amount = double.tryParse(text);
              if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(text) ||
                  amount == null || !amount.isFinite ||
                  amount <= 0 || amount > 100) {
                setDialogState(() => validationError =
                    'Use a positive amount up to 100, with at most 2 decimal places.');
                return;
              }
              Navigator.pop(dialogContext, _RecipeLogChoice(amount, mealType));
            },
            child: const Text('Add to diary'),
          ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;

  final accessToken = context.read<AuthState>().accessToken;
  if (accessToken == null || accessToken.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please log in again.')),
    );
    return;
  }
  try {
    await RecipeLogService().addRecipeToDiary(
      accessToken: accessToken,
      recipeId: recipeId,
      servings: choice.servings,
      mealType: choice.mealType,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$recipeName added to your food diary.')),
    );
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not log recipe: $error')),
    );
  }
}
