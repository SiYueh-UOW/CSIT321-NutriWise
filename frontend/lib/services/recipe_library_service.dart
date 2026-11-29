import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/custom_recipe_nutrient.dart';

class LibraryIngredient {
  final int foodId;
  final String foodName;
  final double quantity;
  final String unit;

  const LibraryIngredient({
    required this.foodId,
    required this.foodName,
    required this.quantity,
    required this.unit,
  });

  factory LibraryIngredient.fromJson(Map<String, dynamic> json) {
    return LibraryIngredient(
      foodId: (json['food_id'] as num).toInt(),
      foodName: json['food_name'] as String? ?? 'Unknown ingredient',
      quantity: (json['quantity'] as num).toDouble(),
      unit: json['unit'] as String? ?? '',
    );
  }
}

/// Nutritional values from FastAPI are for ONE serving of the recipe.
/// Null omega values mean unknown, not zero.
class LibraryRecipe {
  final int recipeId;
  final String name;
  final String description;
  final String instructions;
  final int servings;
  final double caloriesKcal;
  final double proteinG;
  final double? omega3G;
  final double? omega6G;
  final String allergenReviewStatus;
  final List<String> diets;
  final List<String> allergens;
  final List<LibraryIngredient> ingredients;
  final List<CustomRecipeNutrient> customNutrients;
  final bool isMine;
  final bool isSaved;

  const LibraryRecipe({
    required this.recipeId,
    required this.name,
    required this.description,
    required this.instructions,
    required this.servings,
    required this.caloriesKcal,
    required this.proteinG,
    required this.omega3G,
    required this.omega6G,
    required this.allergenReviewStatus,
    required this.diets,
    required this.allergens,
    required this.ingredients,
    required this.customNutrients,
    required this.isMine,
    required this.isSaved,
  });

  factory LibraryRecipe.fromJson(Map<String, dynamic> json) {
    return LibraryRecipe(
      recipeId: (json['recipe_id'] as num).toInt(),
      name: json['name'] as String? ?? 'Unnamed recipe',
      description: json['description'] as String? ?? '',
      instructions: json['instructions'] as String? ?? '',
      servings: (json['servings'] as num).toInt(),
      caloriesKcal: (json['calories_kcal'] as num).toDouble(),
      proteinG: (json['protein_g'] as num).toDouble(),
      omega3G: (json['omega3_g'] as num?)?.toDouble(),
      omega6G: (json['omega6_g'] as num?)?.toDouble(),
      allergenReviewStatus:
          json['allergen_review_status'] as String? ?? 'UNVERIFIED',
      diets: (json['diets'] as List<dynamic>? ?? []).whereType<String>().toList(),
      allergens:
          (json['allergens'] as List<dynamic>? ?? []).whereType<String>().toList(),
      ingredients: (json['ingredients'] as List<dynamic>? ?? [])
          .map((value) => LibraryIngredient.fromJson(
                Map<String, dynamic>.from(value as Map),
              ))
          .toList(),
      customNutrients: (json['custom_nutrients'] as List<dynamic>? ?? [])
          .map((item) => CustomRecipeNutrient.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
      isMine: json['is_mine'] == true,
      isSaved: json['is_saved'] == true,
    );
  }
}

class RecipeFood {
  final int id;
  final String name;
  final double defaultServingSize;
  final String servingUnit;
  final double caloriesKcal;
  final double proteinG;
  final double? omega3G;
  final double? omega6G;

  const RecipeFood({
    required this.id, required this.name, required this.defaultServingSize,
    required this.servingUnit, required this.caloriesKcal,
    required this.proteinG, required this.omega3G, required this.omega6G,
  });

  factory RecipeFood.fromJson(Map<String, dynamic> json) => RecipeFood(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    defaultServingSize: (json['default_serving_size'] as num).toDouble(),
    servingUnit: json['serving_unit'] as String,
    caloriesKcal: (json['calories_kcal'] as num).toDouble(),
    proteinG: (json['protein_g'] as num).toDouble(),
    omega3G: (json['omega3_g'] as num?)?.toDouble(),
    omega6G: (json['omega6_g'] as num?)?.toDouble(),
  );
}

class DraftRecipeIngredient {
  final RecipeFood food;
  final double quantity;
  const DraftRecipeIngredient({required this.food, required this.quantity});

  Map<String, dynamic> toJson() => {
    'food_id': food.id,
    'quantity': quantity,
    'unit': food.servingUnit,
  };
}

class RecipeLibraryService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  Future<List<LibraryRecipe>> getRecipes(String token) async {
    final response = await http
        .get(Uri.parse('$baseUrl/recipes'), headers: _headers(token))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 401) {
      throw Exception('Session expired. Please log in again.');
    }
    if (response.statusCode != 200) {
      throw Exception('Could not load recipes (HTTP ${response.statusCode}).');
    }
    final body = jsonDecode(response.body) as List<dynamic>;
    return body
        .map((value) => LibraryRecipe.fromJson(
              Map<String, dynamic>.from(value as Map),
            ))
        .toList();
  }

  Future<void> setFavourite(String token, int recipeId, bool saved) async {
    final url = Uri.parse('$baseUrl/recipes/$recipeId/favourite');
    final response = await (saved
            ? http.post(url, headers: _headers(token))
            : http.delete(url, headers: _headers(token)))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Could not update saved recipes (HTTP ${response.statusCode}).');
    }
  }

  Future<List<RecipeFood>> getFoods(String token) async {
    final response = await http
        .get(Uri.parse('$baseUrl/foods?limit=100'), headers: _headers(token))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Could not load ingredient foods (HTTP ${response.statusCode}).');
    }
    final items = jsonDecode(response.body) as List<dynamic>;
    return items.map((item) => RecipeFood.fromJson(
      Map<String, dynamic>.from(item as Map),
    )).toList();
  }

  Map<String, dynamic> recipeBody({
    required String name,
    required String description,
    required String instructions,
    required int servings,
    required Set<String> diets,
    required List<DraftRecipeIngredient> ingredients,
  }) => {
    'name': name,
    'description': description,
    'instructions': instructions,
    'servings': servings,
    'diets': diets.toList(),
    'ingredients': ingredients.map((e) => e.toJson()).toList(),
  };

  Future<LibraryRecipe> saveRecipe(
    String token, Map<String, dynamic> body, {int? recipeId}
  ) async {
    final url = Uri.parse(recipeId == null
        ? '$baseUrl/recipes' : '$baseUrl/recipes/$recipeId');
    final response = await (recipeId == null
            ? http.post(url, headers: _headers(token), body: jsonEncode(body))
            : http.put(url, headers: _headers(token), body: jsonEncode(body)))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_apiError(response, 'Could not save recipe'));
    }
    return LibraryRecipe.fromJson(
        Map<String, dynamic>.from(jsonDecode(response.body) as Map));
  }

  Future<void> deleteRecipe(String token, int recipeId) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/recipes/$recipeId'), headers: _headers(token))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 204) {
      throw Exception(_apiError(response, 'Could not delete recipe'));
    }
  }

  String _apiError(http.Response response, String fallback) {
    if (response.statusCode == 401) return 'Session expired. Please log in again.';
    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final detail = decoded['detail'];
      if (detail is String) return detail;
      if (detail is List) {
        return detail.map((item) => item is Map ? item['msg'].toString() : item.toString())
            .join('; ');
      }
    } catch (_) { /* Backend did not send a JSON error. */ }
    return '$fallback (HTTP ${response.statusCode}).';
  }

}
