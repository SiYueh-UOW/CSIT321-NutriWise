import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Response for one food created through POST /foods.
class SavedManualFood {
  final int id;
  final String name;
  final double calories;
  final double protein;
  final double? omega3;
  final double? omega6;

  const SavedManualFood({
    required this.id,
    required this.name,
    required this.calories,
    required this.protein,
    this.omega3,
    this.omega6,
  });

  static double _asNumber(dynamic value) =>
      value is num ? value.toDouble() : double.parse(value.toString());

  factory SavedManualFood.fromJson(Map<String, dynamic> data) => SavedManualFood(
        id: (data['id'] as num).toInt(),
        name: data['name'] as String,
        calories: _asNumber(data['calories_kcal']),
        protein: _asNumber(data['protein_g']),
        omega3: data['omega3_g'] == null ? null : _asNumber(data['omega3_g']),
        omega6: data['omega6_g'] == null ? null : _asNumber(data['omega6_g']),
      );
}

class ManualFoodService {
  static const String baseUrl = ApiConfig.baseUrl;

  Future<SavedManualFood> createFood({
    required String accessToken,
    required String name,
    required double calories,
    required double protein,
    double? omega3,
    double? omega6,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/foods'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'name': name,
        'calories_kcal': calories,
        'protein_g': protein,
        'omega3_g': omega3,
        'omega6_g': omega6,
        'serving_size': 100,
        'serving_unit': 'g',
      }),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 201) {
      String message = 'HTTP ${response.statusCode}';
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['detail'] != null) {
          message = data['detail'].toString();
        }
      } catch (_) {
        // Preserve a readable error when the server response isn't JSON.
      }
      throw Exception(message);
    }
    return SavedManualFood.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }
}
