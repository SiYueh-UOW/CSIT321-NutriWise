/// Plain data holders used to pass a specific record (the recipe/profile/
/// account/food-entry the user actually tapped) between your own screens
/// via Navigator route arguments.
///
/// These are frontend-only — they just carry whatever a list screen already
/// knows about a row forward to its detail/edit screen, so that screen shows
/// the right record instead of a hardcoded placeholder. When the backend is
/// ready, the list screens below will populate these from the API response
/// instead of from a static sample list; nothing downstream needs to change.

class Recipe {
  final String id;
  final String name;
  final String kcal;
  final String protein;
  final String prepTime;
  final List<String> ingredients;
  final List<String> steps;

  const Recipe({
    required this.id,
    required this.name,
    required this.kcal,
    required this.protein,
    required this.prepTime,
    required this.ingredients,
    required this.steps,
  });
}

class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String age;
  final String heightCm;
  final String weightKg;
  final String bmi;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.bmi,
  });
}

class UserAccount {
  final String id;
  final String username;
  final String email;
  final bool suspended;

  const UserAccount({
    required this.id,
    required this.username,
    required this.email,
    required this.suspended,
  });
}

class Nutrient {
  final String id;
  final String name;
  final String unit;
  final bool required;

  const Nutrient({
    required this.id,
    required this.name,
    required this.unit,
    required this.required,
  });
}

class FoodEntry {
  final String id;
  final String name;
  final String calories;
  final String protein;
  final String fat;
  final String? omega3;
  final String? omega6;

  const FoodEntry({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.fat,
    this.omega3,
    this.omega6,
  });
}
