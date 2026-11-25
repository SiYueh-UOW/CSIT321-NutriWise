import 'food.dart';

enum RecipeFilter { all, saved, mine }

class RecipeIngredient {
  final Food food;
  final double grams;
  const RecipeIngredient({required this.food, required this.grams});
}

/// A recipe's nutrition is calculated from its ingredients (US#62),
/// then divided by [servings] to give the per-serving values shown in the UI.
class Recipe {
  final String id;
  final String name;
  final int servings;
  final List<RecipeIngredient> ingredients;
  final Set<String> diets; // e.g. Vegetarian, Vegan, Gluten-free
  final bool isMine;       // created by the user (US#61), so editable/deletable

  const Recipe({
    required this.id,
    required this.name,
    required this.servings,
    required this.ingredients,
    this.diets = const {},
    this.isMine = false,
  });

  double _sum(double Function(RecipeIngredient) pick) =>
      ingredients.fold(0.0, (s, i) => s + pick(i)) / (servings <= 0 ? 1 : servings);

  double get kcal => _sum((i) => i.food.kcalFor(i.grams));
  double get protein => _sum((i) => i.food.proteinFor(i.grams));
  double get omega3 => _sum((i) => i.food.omega3For(i.grams));
  double get omega6 => _sum((i) => i.food.omega6For(i.grams));

  Set<String> get allergens =>
      ingredients.fold(<String>{}, (s, i) => s..addAll(i.food.allergens));

  Recipe copyWith({
    String? name,
    int? servings,
    List<RecipeIngredient>? ingredients,
    Set<String>? diets,
  }) =>
      Recipe(
        id: id,
        name: name ?? this.name,
        servings: servings ?? this.servings,
        ingredients: ingredients ?? this.ingredients,
        diets: diets ?? this.diets,
        isMine: isMine,
      );
}
