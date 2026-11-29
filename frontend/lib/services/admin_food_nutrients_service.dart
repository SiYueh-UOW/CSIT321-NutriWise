import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Amounts are for ONE default serving of the food, not necessarily 100g.
/// A null amount means unknown; 0 means a measured zero.
/// FastAPI's Decimal fields are serialized as JSON strings by Pydantic v2.
double _toDouble(dynamic value) =>
    value is num ? value.toDouble() : double.parse(value.toString());
class AdminCustomNutrientValue {
  final int nutrientId;
  final String code;
  final String name;
  final String unit;
  final bool isActive;
  final double? amount;

  const AdminCustomNutrientValue({
    required this.nutrientId,
    required this.code,
    required this.name,
    required this.unit,
    required this.isActive,
    required this.amount,
  });

  factory AdminCustomNutrientValue.fromJson(Map<String, dynamic> json) =>
      AdminCustomNutrientValue(
        nutrientId: (json['nutrient_id'] as num).toInt(),
        code: json['code'] as String? ?? '',
        name: json['name'] as String? ?? '',
        unit: json['unit'] as String? ?? '',
        isActive: json['is_active'] as bool? ?? false,
        amount: json['amount'] == null
            ? null
            : _toDouble(json['amount']),
      );
}

class AdminFoodCustomNutrients {
  final int foodId;
  final String foodName;
  final double servingSize;
  final String servingUnit;
  final List<AdminCustomNutrientValue> nutrients;

  const AdminFoodCustomNutrients({
    required this.foodId,
    required this.foodName,
    required this.servingSize,
    required this.servingUnit,
    required this.nutrients,
  });

  factory AdminFoodCustomNutrients.fromJson(Map<String, dynamic> json) =>
      AdminFoodCustomNutrients(
        foodId: (json['food_id'] as num).toInt(),
        foodName: json['food_name'] as String? ?? '',
        servingSize: _toDouble(json['default_serving_size']),
        servingUnit: json['serving_unit'] as String? ?? '',
        nutrients: (json['nutrients'] as List<dynamic>? ?? [])
            .map((item) => AdminCustomNutrientValue.fromJson(
                Map<String, dynamic>.from(item as Map)))
            .toList(),
      );
}

class AdminFoodNutrientsService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  String _error(http.Response response) {
    try {
      final json = jsonDecode(response.body);
      if (json is Map && json['detail'] is String) {
        return json['detail'] as String;
      }
      if (json is Map && json['detail'] is List) {
        final entries = json['detail'] as List;
        if (entries.isNotEmpty && entries.first is Map) {
          return (entries.first as Map)['msg']?.toString() ??
              'Invalid nutrient amount.';
        }
      }
    } catch (_) {
      // Unexpected HTML or empty error response.
    }
    return 'Request failed (HTTP ${response.statusCode}).';
  }

  Future<AdminFoodCustomNutrients> getFood(String token, int foodId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/food-nutrients/$foodId'),
      headers: _headers(token),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_error(response));
    return AdminFoodCustomNutrients.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  /// Partial update: only the IDs supplied here are modified. Null clears
  /// the value; zero is stored as a real measured amount.
  Future<AdminFoodCustomNutrients> saveFood(
    String token,
    int foodId,
    Map<int, double?> values,
  ) async {
    final response = await http.put(
      Uri.parse('$baseUrl/admin/food-nutrients/$foodId'),
      headers: _headers(token),
      body: jsonEncode({
        'values': [
          for (final entry in values.entries)
            {'nutrient_id': entry.key, 'amount': entry.value},
        ],
      }),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_error(response));
    return AdminFoodCustomNutrients.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }
}
