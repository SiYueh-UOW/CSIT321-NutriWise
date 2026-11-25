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

class FoodRecord {
  final String id;
  final String name;
  final String kcal;
  final String protein;
  final String source; // 'Food API' or 'User submitted'
  final String status; // 'Verified' or 'Flagged'

  const FoodRecord({
    required this.id,
    required this.name,
    required this.kcal,
    required this.protein,
    required this.source,
    required this.status,
  });
}

class RecipeRecord {
  final String id;
  final String name;
  final String ingredients;
  final String? submittedBy; // null if sourced from Recipe API
  final String? submittedTimeText; // e.g. "2 days ago"; null if from Recipe API
  final String status; // 'Verified' or 'Flagged'

  const RecipeRecord({
    required this.id,
    required this.name,
    required this.ingredients,
    this.submittedBy,
    this.submittedTimeText,
    required this.status,
  });

  bool get fromApi => submittedBy == null;
}

class RegisteredUser {
  final String id;
  final String name;
  final String registeredText; // e.g. "Registered 12 Jan 2026"
  final String activityText; // e.g. "Active today", "Last seen 42d ago"
  final String status; // 'Active', 'Inactive', or 'Suspended'

  const RegisteredUser({
    required this.id,
    required this.name,
    required this.registeredText,
    required this.activityText,
    required this.status,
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
