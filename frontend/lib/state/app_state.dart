import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import '../data/sample_foods.dart';
import '../data/sample_recipes.dart';
import '../models/food.dart';
import '../models/recipe.dart';
import '../models/report_metric.dart';

class DaySummary {
  final DateTime day;
  final double kcal;
  final double protein;
  final double omega3;
  final double omega6;
  final int items;
  final int waterMl;
  const DaySummary({
    required this.day,
    required this.kcal,
    required this.protein,
    required this.omega3,
    required this.omega6,
    required this.items,
    required this.waterMl,
  });
}

class Recommendation {
  final Recipe recipe;
  final double score;
  final List<String> reasons; // US#56 why it is recommended
  final bool omega3Rich;      // US#55
  const Recommendation({
    required this.recipe,
    required this.score,
    required this.reasons,
    required this.omega3Rich,
  });
}

/// In-memory app state for the USER side. Screens only talk to this class,
/// so when FastAPI is ready you replace the bodies of these methods with
/// API calls and the screens don't change.
class AppState extends ChangeNotifier {
  /// Assumed daily omega-3 target (g). The user stories don't define one;
  /// this should become admin-configurable later (US#18).
  static const double omega3TargetG = 1.6;

  UserProfile profile = const UserProfile(
    name: 'Alex Tan',
    email: 'alex@example.com',
    heightCm: 170,
    weightKg: 65,
  );
  UserGoals goals = const UserGoals();
  final List<Food> foods = List.of(sampleFoods);
  final List<Recipe> recipes = [];
  final List<FoodLog> logs = [];
  final Set<String> savedRecipeIds = {};
  final Set<String> favouriteFoodIds = {};
  final Map<String, int> _waterLog = {}; // water (ml) per day
  bool remindersEnabled = true;
  final Map<Meal, TimeOfDay> reminderTimes = {
    Meal.breakfast: const TimeOfDay(hour: 9, minute: 0),
    Meal.lunch: const TimeOfDay(hour: 13, minute: 0),
    Meal.dinner: const TimeOfDay(hour: 19, minute: 30),
  };
  int _nextId = 1;

  AppState() {
    recipes.addAll(buildSampleRecipes(foods));
    _seedHistory();
  }

  /// Sample logs for the previous 29 days so history/reports have something to show.
  void _seedHistory() {
    final byId = {for (final f in foods) f.id: f};
    final plan = <List<(String, double, Meal)>>[
      [('f6', 200.0, Meal.breakfast), ('f2', 150.0, Meal.lunch), ('f3', 200.0, Meal.lunch), ('f1', 150.0, Meal.dinner), ('f12', 100.0, Meal.dinner)],
      [('f4', 100.0, Meal.breakfast), ('f13', 70.0, Meal.breakfast), ('f2', 180.0, Meal.lunch), ('f3', 250.0, Meal.lunch), ('f5', 120.0, Meal.snack)],
      [('f14', 200.0, Meal.breakfast), ('f8', 20.0, Meal.snack), ('f11', 150.0, Meal.lunch), ('f3', 200.0, Meal.lunch), ('f20', 150.0, Meal.dinner), ('f19', 200.0, Meal.dinner)],
      [('f6', 150.0, Meal.breakfast), ('f7', 200.0, Meal.breakfast), ('f16', 90.0, Meal.lunch), ('f13', 70.0, Meal.lunch), ('f2', 150.0, Meal.dinner), ('f3', 200.0, Meal.dinner), ('f17', 30.0, Meal.snack)],
      [('f4', 100.0, Meal.breakfast), ('f10', 70.0, Meal.breakfast), ('f1', 150.0, Meal.lunch), ('f3', 200.0, Meal.lunch), ('f18', 150.0, Meal.snack)],
      [('f15', 30.0, Meal.breakfast), ('f7', 200.0, Meal.breakfast), ('f2', 150.0, Meal.lunch), ('f3', 250.0, Meal.lunch), ('f12', 120.0, Meal.lunch), ('f11', 150.0, Meal.dinner)],
    ];
    final now = DateTime.now();
    for (var d = 0; d < 29; d++) {
      if (d % 11 == 5) continue; // a few days with nothing logged
      final day = now.subtract(Duration(days: d + 1));
      final factor = 0.85 + 0.3 * ((d * 7) % 10) / 10;
      for (final e in plan[d % plan.length]) {
        logs.add(FoodLog(
          id: 'l${_nextId++}',
          food: byId[e.$1]!,
          grams: e.$2 * factor,
          meal: e.$3,
          loggedAt: DateTime(day.year, day.month, day.day, 12),
        ));
      }
      _waterLog[_dayKey(day)] = 1200 + (d * 370) % 1300;
    }
  }

  // ---------- profile & goals (US#23-25, #27-31) ----------
  void updateProfile({required double heightCm, required double weightKg}) {
    profile = profile.copyWith(heightCm: heightCm, weightKg: weightKg);
    notifyListeners();
  }

  void updateGoals(UserGoals g) {
    goals = g;
    notifyListeners();
  }

  // ---------- food search, favourites, manual entry (US#26, #35, #36) ----------
  List<Food> searchFoods(String query, {bool favouritesOnly = false}) {
    final q = query.trim().toLowerCase();
    return foods.where((f) {
      if (favouritesOnly && !favouriteFoodIds.contains(f.id)) return false;
      return q.isEmpty || f.name.toLowerCase().contains(q);
    }).toList();
  }

  void toggleFavouriteFood(String id) {
    if (!favouriteFoodIds.remove(id)) favouriteFoodIds.add(id);
    notifyListeners();
  }

  Food addCustomFood({
    required String name,
    required double kcal,
    required double protein,
    double omega3 = 0,
    double omega6 = 0,
  }) {
    final f = Food(
      id: 'c${_nextId++}',
      name: name,
      kcal: kcal,
      protein: protein,
      omega3: omega3,
      omega6: omega6,
    );
    foods.add(f);
    notifyListeners();
    return f;
  }

  // ---------- food logs (US#32-34, #37, #38) ----------
  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<FoodLog> get todayLogs {
    final now = DateTime.now();
    return logs.where((l) => _sameDay(l.loggedAt, now)).toList();
  }

  List<FoodLog> logsForMeal(Meal m) =>
      todayLogs.where((l) => l.meal == m).toList();

  void addLog(Food food, double grams, Meal meal) {
    logs.add(FoodLog(
      id: 'l${_nextId++}',
      food: food,
      grams: grams,
      meal: meal,
      loggedAt: DateTime.now(),
    ));
    notifyListeners();
  }

  void updateLog(String id, {required double grams, required Meal meal}) {
    final i = logs.indexWhere((l) => l.id == id);
    if (i == -1) return;
    logs[i] = logs[i].copyWith(grams: grams, meal: meal);
    notifyListeners();
  }

  void deleteLog(String id) {
    logs.removeWhere((l) => l.id == id);
    notifyListeners();
  }

  // ---------- daily totals (US#42-49) ----------
  double get totalKcal => todayLogs.fold(0.0, (s, l) => s + l.kcal);
  double get totalProtein => todayLogs.fold(0.0, (s, l) => s + l.protein);
  double get totalOmega3 => todayLogs.fold(0.0, (s, l) => s + l.omega3);
  double get totalOmega6 => todayLogs.fold(0.0, (s, l) => s + l.omega6);
  double get remainingKcal => goals.calories - totalKcal;

  /// Which foods contributed most to a nutrient (US#47, #48).
  List<MapEntry<String, double>> topContributors(
    double Function(FoodLog) pick, {
    int n = 3,
  }) {
    final map = <String, double>{};
    for (final l in todayLogs) {
      map[l.food.name] = (map[l.food.name] ?? 0) + pick(l);
    }
    final list = map.entries.where((e) => e.value > 0).toList();
    list.sort((a, b) => b.value.compareTo(a.value));
    return list.take(n).toList();
  }

  // ---------- history (US#39, and reports later) ----------
  DaySummary summaryFor(DateTime day) {
    final ls = logs.where((l) => _sameDay(l.loggedAt, day)).toList();
    return DaySummary(
      day: day,
      kcal: ls.fold(0.0, (s, l) => s + l.kcal),
      protein: ls.fold(0.0, (s, l) => s + l.protein),
      omega3: ls.fold(0.0, (s, l) => s + l.omega3),
      omega6: ls.fold(0.0, (s, l) => s + l.omega6),
      items: ls.length,
      waterMl: _waterOn(day),
    );
  }

  /// Summaries for the last [n] days, most recent first (today included).
  List<DaySummary> lastDays(int n) {
    final now = DateTime.now();
    return List.generate(n, (i) => summaryFor(now.subtract(Duration(days: i))));
  }

  // ---------- water (US#50, #51) ----------
  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';
  int _waterOn(DateTime d) => _waterLog[_dayKey(d)] ?? 0;
  int get waterMl => _waterOn(DateTime.now());

  void addWater(int ml) {
    final k = _dayKey(DateTime.now());
    _waterLog[k] = (_waterLog[k] ?? 0) + ml;
    notifyListeners();
  }

  void resetWater() {
    _waterLog[_dayKey(DateTime.now())] = 0;
    notifyListeners();
  }

  // ---------- recipes (US#60-66) ----------
  Recipe? recipeById(String id) {
    for (final r in recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  List<Recipe> searchRecipes(String query, RecipeFilter filter) {
    final q = query.trim().toLowerCase();
    return recipes.where((r) {
      if (filter == RecipeFilter.saved && !savedRecipeIds.contains(r.id)) return false;
      if (filter == RecipeFilter.mine && !r.isMine) return false;
      return q.isEmpty || r.name.toLowerCase().contains(q);
    }).toList();
  }

  String newRecipeId() => 'u${_nextId++}';

  void addRecipe(Recipe r) {
    recipes.add(r);
    notifyListeners();
  }

  void updateRecipe(Recipe r) {
    final i = recipes.indexWhere((x) => x.id == r.id);
    if (i == -1) return;
    recipes[i] = r;
    notifyListeners();
  }

  void deleteRecipe(String id) {
    recipes.removeWhere((r) => r.id == id);
    savedRecipeIds.remove(id);
    notifyListeners();
  }

  void toggleSavedRecipe(String id) {
    if (!savedRecipeIds.remove(id)) savedRecipeIds.add(id);
    notifyListeners();
  }

  /// Adds every ingredient of a recipe to today's food log (US#66).
  void logRecipe(Recipe r, double servingsEaten, Meal meal) {
    final factor = servingsEaten / (r.servings <= 0 ? 1 : r.servings);
    for (final ing in r.ingredients) {
      logs.add(FoodLog(
        id: 'l${_nextId++}',
        food: ing.food,
        grams: ing.grams * factor,
        meal: meal,
        loggedAt: DateTime.now(),
      ));
    }
    notifyListeners();
  }

  // ---------- recommendations (US#52-59) ----------
  /// Rule-based: filter first (allergies, diet, calories), then rank by how
  /// well each meal closes today's protein / omega-3 gaps.
  List<Recommendation> recommendations() {
    final remaining = remainingKcal;
    if (remaining <= 0) return [];
    final proteinGap = max(0.0, goals.proteinG - totalProtein);
    final omega3Gap = max(0.0, omega3TargetG - totalOmega3);

    final out = <Recommendation>[];
    for (final r in recipes) {
      if (r.allergens.intersection(goals.allergies).isNotEmpty) continue; // #59
      if (!r.diets.containsAll(goals.diets)) continue;                    // #58
      if (r.kcal > remaining) continue;                                   // #53

      final pScore = proteinGap > 0 ? min(r.protein, proteinGap) / proteinGap : 0.0;
      final oScore = omega3Gap > 0 ? min(r.omega3, omega3Gap) / omega3Gap : 0.0;
      final fit = (1 - ((r.kcal / remaining) - 0.5).abs() * 2).clamp(0.0, 1.0).toDouble();
      final score = 0.4 * pScore + 0.4 * oScore + 0.2 * fit;                // #54

      final omega3Rich = omega3Gap > 0 && r.omega3 >= 1.0;                  // #55
      final reasons = <String>[
        'Fits your remaining ${remaining.round()} kcal (${r.kcal.round()} kcal per serving)',
        if (proteinGap > 0 && r.protein >= 10)
          'Adds ${r.protein.round()} g protein toward your ${goals.proteinG} g goal',
        if (omega3Rich)
          'Omega-3 rich (${r.omega3.toStringAsFixed(1)} g). You have had ${totalOmega3.toStringAsFixed(1)} of ${omega3TargetG.toStringAsFixed(1)} g today',
        if (goals.diets.isNotEmpty) 'Matches your preferences: ${goals.diets.join(', ')}',
      ];
      out.add(Recommendation(recipe: r, score: score, reasons: reasons, omega3Rich: omega3Rich));
    }
    out.sort((a, b) => b.score.compareTo(a.score));
    return out;
  }

  // ---------- reports (US#67-74) ----------
  List<FoodLog> logsOn(DateTime day) =>
      logs.where((l) => _sameDay(l.loggedAt, day)).toList();

  double valueFor(DaySummary d, ReportMetric m) => switch (m) {
        ReportMetric.calories => d.kcal,
        ReportMetric.protein => d.protein,
        ReportMetric.omega3 => d.omega3,
        ReportMetric.omega6 => d.omega6,
        ReportMetric.water => d.waterMl.toDouble(),
      };

  /// null = no goal for that metric (omega-6 has none in the user stories).
  double? goalFor(ReportMetric m) => switch (m) {
        ReportMetric.calories => goals.calories.toDouble(),
        ReportMetric.protein => goals.proteinG.toDouble(),
        ReportMetric.water => goals.waterMl.toDouble(),
        ReportMetric.omega3 => omega3TargetG,
        ReportMetric.omega6 => null,
      };

  /// Calories: at or under goal. Everything else: at or over goal.
  bool metGoal(ReportMetric m, double v) {
    final g = goalFor(m);
    if (g == null || v <= 0) return false;
    return m == ReportMetric.calories ? v <= g : v >= g;
  }

  // ---------- meal reminders (US#40) ----------
  void setRemindersEnabled(bool v) {
    remindersEnabled = v;
    notifyListeners();
  }

  void setReminderTime(Meal m, TimeOfDay t) {
    reminderTimes[m] = t;
    notifyListeners();
  }

  /// The most recent reminder that is due and has no food logged yet.
  List<String> missedMealReminders() {
    if (!remindersEnabled) return [];
    final now = TimeOfDay.now();
    final nowMin = now.hour * 60 + now.minute;
    String? latest;
    for (final m in [Meal.breakfast, Meal.lunch, Meal.dinner]) {
      final t = reminderTimes[m];
      if (t == null) continue;
      if (nowMin >= t.hour * 60 + t.minute && logsForMeal(m).isEmpty) {
        latest = "You haven't logged ${m.name} yet. Tap to add it.";
      }
    }
    return latest == null ? [] : [latest];
  }
}
