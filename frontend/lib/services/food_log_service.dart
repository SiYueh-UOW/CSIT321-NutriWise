import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// One food log returned by the FastAPI backend.
/// Nutrient values are already calculated for the logged quantity.
class ApiFoodLog {
  final int id;
  final int? foodId;
  final String foodName;
  final String mealType;
  final double quantity;
  final String servingUnit;
  final double caloriesKcal;
  final double proteinG;
  final double omega3G;
  final double omega6G;
  final DateTime loggedAt;

  const ApiFoodLog({
    required this.id,
    required this.foodId,
    required this.foodName,
    required this.mealType,
    required this.quantity,
    required this.servingUnit,
    required this.caloriesKcal,
    required this.proteinG,
    required this.omega3G,
    required this.omega6G,
    required this.loggedAt,
  });

  factory ApiFoodLog.fromJson(Map<String, dynamic> data) {
    return ApiFoodLog(
      id: (data['id'] as num).toInt(),
      foodId: (data['food_id'] as num?)?.toInt(),
      foodName: data['food_name'] as String,
      mealType: data['meal_type'] as String,
      quantity: (data['quantity'] as num).toDouble(),
      servingUnit: data['serving_unit'] as String,
      caloriesKcal: (data['calories_kcal'] as num).toDouble(),
      proteinG: (data['protein_g'] as num).toDouble(),
      omega3G: (data['omega3_g'] as num).toDouble(),
      omega6G: (data['omega6_g'] as num).toDouble(),
      loggedAt: DateTime.parse(data['logged_at'] as String),
    );
  }
}

class FoodLogService {
  static const String baseUrl = ApiConfig.baseUrl;

  /// Existing POST: create a food log in MySQL through FastAPI.
  Future<Map<String, dynamic>> createFoodLog({
    required String accessToken,
    required int foodId,
    required double quantity,
    required String mealType,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/food-logs'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'food_id': foodId,
            'quantity': quantity,
            'meal_type': mealType,
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 201) {
      throw Exception(
        'Could not save food log. HTTP ${response.statusCode}: '
        '${response.body}',
      );
    }

    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  /// New GET: retrieve the logged-in user's food logs for today.
  /// The backend uses its configured local timezone for the current day.
  Future<List<ApiFoodLog>> getFoodLogs(String accessToken) async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/food-logs'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Could not retrieve food logs. HTTP ${response.statusCode}: '
        '${response.body}',
      );
    }

    final data = jsonDecode(response.body) as List<dynamic>;
    return data
        .map((item) => ApiFoodLog.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  /// New DELETE: permanently remove an existing log from MySQL.
  Future<void> deleteFoodLog({
    required String accessToken,
    required int logId,
  }) async {
    final response = await http
        .delete(
          Uri.parse('$baseUrl/food-logs/$logId'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 204) {
      throw Exception(
        'Could not delete food log. HTTP ${response.statusCode}: '
        '${response.body}',
      );
    }
  }

  /// Update a saved entry in MySQL. FastAPI recalculates its nutrient values.
  Future<ApiFoodLog> updateFoodLog({
    required String accessToken,
    required int logId,
    required double quantity,
    required String mealType,
  }) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/food-logs/$logId'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'quantity': quantity,
            'meal_type': mealType,
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Could not update food log. HTTP ${response.statusCode}: '
        '${response.body}',
      );
    }

    return ApiFoodLog.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

}
