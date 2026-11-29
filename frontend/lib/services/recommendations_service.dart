import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/custom_recipe_nutrient.dart';

/// Details for a database recipe ingredient.
class RecommendationIngredient {
  final int foodId;
  final String foodName;
  final double quantity;
  final String unit;

  const RecommendationIngredient({
    required this.foodId,
    required this.foodName,
    required this.quantity,
    required this.unit,
  });

  factory RecommendationIngredient.fromJson(Map<String, dynamic> json) {
    return RecommendationIngredient(
      foodId: (json['food_id'] as num).toInt(),
      foodName: json['food_name'] as String? ?? 'Unknown food',
      quantity: (json['quantity'] as num).toDouble(),
      unit: json['unit'] as String? ?? '',
    );
  }
}

/// One ranked recipe returned by GET /recommendations.
/// Numeric nutrients are per serving. Unknown omega values stay null.
class RecommendedRecipe {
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
  final List<String> allergens;
  final List<String> diets;
  final List<RecommendationIngredient> ingredients;
  final List<CustomRecipeNutrient> customNutrients;
  final List<String> reasons;
  final bool omega3Rich;
  final double score;

  const RecommendedRecipe({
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
    required this.allergens,
    required this.diets,
    required this.ingredients,
    required this.customNutrients,
    required this.reasons,
    required this.omega3Rich,
    required this.score,
  });

  factory RecommendedRecipe.fromJson(Map<String, dynamic> json) {
    return RecommendedRecipe(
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
      allergens: (json['allergens'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      diets: (json['diets'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      ingredients: (json['ingredients'] as List<dynamic>? ?? [])
          .map((item) => RecommendationIngredient.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
      customNutrients: (json['custom_nutrients'] as List<dynamic>? ?? [])
          .map((item) => CustomRecipeNutrient.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
      reasons: (json['reasons'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      omega3Rich: json['omega3_rich'] == true,
      score: (json['score'] as num?)?.toDouble() ?? 0,
    );
  }
}

/// Remaining amount for a saved additional nutrient goal.
/// Null remainingAmount means today's diary has incomplete measurements.
class CustomNutrientRecommendationGap {
  final int nutrientId;
  final String name;
  final String unit;
  final double targetAmount;
  final double? consumedAmount;
  final double? remainingAmount;
  final bool intakeComplete;

  const CustomNutrientRecommendationGap({
    required this.nutrientId,
    required this.name,
    required this.unit,
    required this.targetAmount,
    required this.consumedAmount,
    required this.remainingAmount,
    required this.intakeComplete,
  });

  factory CustomNutrientRecommendationGap.fromJson(Map<String, dynamic> json) {
    return CustomNutrientRecommendationGap(
      nutrientId: (json['nutrient_id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
      targetAmount: (json['target_amount'] as num).toDouble(),
      consumedAmount: (json['consumed_amount'] as num?)?.toDouble(),
      remainingAmount: (json['remaining_amount'] as num?)?.toDouble(),
      intakeComplete: json['intake_complete'] == true,
    );
  }
}

class RecommendationsResponse {
  final String day;
  final double remainingCaloriesKcal;
  final double proteinGapG;
  final double omega3GapG;
  final List<String> diets;
  final List<String> allergies;
  final List<String> warnings;
  final List<CustomNutrientRecommendationGap> customNutrientGaps;
  final List<RecommendedRecipe> recommendations;

  const RecommendationsResponse({
    required this.day,
    required this.remainingCaloriesKcal,
    required this.proteinGapG,
    required this.omega3GapG,
    required this.diets,
    required this.allergies,
    required this.warnings,
    required this.customNutrientGaps,
    required this.recommendations,
  });

  factory RecommendationsResponse.fromJson(Map<String, dynamic> json) {
    return RecommendationsResponse(
      day: json['day']?.toString() ?? '',
      remainingCaloriesKcal:
          (json['remaining_calories_kcal'] as num).toDouble(),
      proteinGapG: (json['protein_gap_g'] as num).toDouble(),
      omega3GapG: (json['omega3_gap_g'] as num).toDouble(),
      diets: (json['diets'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      allergies: (json['allergies'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      warnings: (json['warnings'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      customNutrientGaps: (json['custom_nutrient_gaps'] as List<dynamic>? ?? [])
          .map((item) => CustomNutrientRecommendationGap.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
      recommendations: (json['recommendations'] as List<dynamic>? ?? [])
          .map((item) => RecommendedRecipe.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
    );
  }
}

class RecommendationsService {
  static const String baseUrl = ApiConfig.baseUrl;

  Future<RecommendationsResponse> getRecommendations(String accessToken) async {
    final response = await http.get(
      Uri.parse('$baseUrl/recommendations'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }
    if (response.statusCode != 200) {
      throw Exception('Could not retrieve meal ideas (HTTP ${response.statusCode}).');
    }

    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Unexpected recommendations response.');
    }
    return RecommendationsResponse.fromJson(data);
  }
}
