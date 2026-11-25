enum Meal { breakfast, lunch, dinner, snack }

extension MealLabel on Meal {
  String get label => name[0].toUpperCase() + name.substring(1);
}

/// Nutrient values are stored PER 100 g. A log entry stores grams eaten,
/// so editing/deleting a log (US#37, #38) automatically fixes the totals.
class Food {
  final String id;
  final String name;
  final double kcal;     // per 100 g
  final double protein;  // g per 100 g
  final double omega3;   // g per 100 g
  final double omega6;   // g per 100 g
  final Set<String> allergens;

  const Food({
    required this.id,
    required this.name,
    required this.kcal,
    required this.protein,
    this.omega3 = 0,
    this.omega6 = 0,
    this.allergens = const {},
  });

  double kcalFor(double grams) => kcal * grams / 100;
  double proteinFor(double grams) => protein * grams / 100;
  double omega3For(double grams) => omega3 * grams / 100;
  double omega6For(double grams) => omega6 * grams / 100;
}

class FoodLog {
  final String id;
  final Food food;
  final double grams;
  final Meal meal;
  final DateTime loggedAt;

  const FoodLog({
    required this.id,
    required this.food,
    required this.grams,
    required this.meal,
    required this.loggedAt,
  });

  double get kcal => food.kcalFor(grams);
  double get protein => food.proteinFor(grams);
  double get omega3 => food.omega3For(grams);
  double get omega6 => food.omega6For(grams);

  FoodLog copyWith({double? grams, Meal? meal}) => FoodLog(
        id: id,
        food: food,
        grams: grams ?? this.grams,
        meal: meal ?? this.meal,
        loggedAt: loggedAt,
      );
}

class UserProfile {
  final String name;
  final String email;
  final double heightCm;
  final double weightKg;

  const UserProfile({
    required this.name,
    required this.email,
    required this.heightCm,
    required this.weightKg,
  });

  /// BMI is computed, never stored (US#23, #24).
  double get bmi {
    final m = heightCm / 100;
    return m <= 0 ? 0 : weightKg / (m * m);
  }

  String get bmiCategory {
    final b = bmi;
    if (b < 18.5) return 'Underweight';
    if (b < 25) return 'Healthy range';
    if (b < 30) return 'Overweight';
    return 'Obese';
  }

  UserProfile copyWith({double? heightCm, double? weightKg}) => UserProfile(
        name: name,
        email: email,
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
      );
}

class UserGoals {
  final int calories;
  final int proteinG;
  final int waterMl;
  final Set<String> diets;
  final Set<String> allergies;

  const UserGoals({
    this.calories = 2000,
    this.proteinG = 60,
    this.waterMl = 2000,
    this.diets = const {},
    this.allergies = const {},
  });
}

Meal defaultMealForNow() {
  final h = DateTime.now().hour;
  if (h < 11) return Meal.breakfast;
  if (h < 15) return Meal.lunch;
  if (h < 21) return Meal.dinner;
  return Meal.snack;
}
