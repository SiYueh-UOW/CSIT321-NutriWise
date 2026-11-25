import '../models/food.dart';
import '../models/recipe.dart';

/// SAMPLE DATA ONLY. Built from the sample foods by id so nutrition is
/// calculated, not hardcoded. Replace with FastAPI data later.
List<Recipe> buildSampleRecipes(List<Food> foods) {
  final byId = {for (final f in foods) f.id: f};
  RecipeIngredient i(String id, double g) => RecipeIngredient(food: byId[id]!, grams: g);

  return [
    Recipe(
      id: 'r1',
      name: 'Baked salmon with rice & broccoli',
      servings: 1,
      ingredients: [i('f1', 150), i('f3', 200), i('f12', 100)],
      diets: {'Pescatarian', 'Gluten-free', 'Halal'},
    ),
    Recipe(
      id: 'r2',
      name: 'Chicken rice bowl',
      servings: 1,
      ingredients: [i('f2', 150), i('f3', 200), i('f12', 80), i('f10', 50)],
      diets: {'Gluten-free', 'Halal'},
    ),
    Recipe(
      id: 'r3',
      name: 'Overnight oats with chia & banana',
      servings: 1,
      ingredients: [i('f6', 150), i('f15', 15), i('f5', 100), i('f7', 150)],
      diets: {'Vegetarian'},
    ),
    Recipe(
      id: 'r4',
      name: 'Greek yogurt, walnuts & apple',
      servings: 1,
      ingredients: [i('f14', 200), i('f8', 20), i('f18', 100)],
      diets: {'Vegetarian', 'Gluten-free'},
    ),
    Recipe(
      id: 'r5',
      name: 'Tofu & broccoli stir-fry with rice',
      servings: 1,
      ingredients: [i('f11', 150), i('f12', 120), i('f3', 150)],
      diets: {'Vegan', 'Vegetarian', 'Pescatarian', 'Halal', 'Gluten-free'},
    ),
    Recipe(
      id: 'r6',
      name: 'Egg & avocado toast',
      servings: 1,
      ingredients: [i('f13', 70), i('f4', 100), i('f10', 70)],
      diets: {'Vegetarian'},
    ),
    Recipe(
      id: 'r7',
      name: 'Sardine & avocado toast',
      servings: 1,
      ingredients: [i('f16', 90), i('f13', 70), i('f10', 50)],
      diets: {'Pescatarian'},
    ),
    Recipe(
      id: 'r8',
      name: 'Shrimp, sweet potato & broccoli',
      servings: 1,
      ingredients: [i('f20', 150), i('f19', 200), i('f12', 100)],
      diets: {'Pescatarian', 'Gluten-free', 'Halal'},
    ),
    Recipe(
      id: 'r9',
      name: 'Chia pudding with banana',
      servings: 1,
      ingredients: [i('f15', 30), i('f7', 200), i('f5', 80)],
      diets: {'Vegetarian', 'Gluten-free'},
    ),
  ];
}
