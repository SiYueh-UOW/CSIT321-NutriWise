import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Adds ONE recipe entry to the persistent MySQL food diary.
/// Nutrients (including active custom nutrients) are snapshotted server-side.
class RecipeLogService {
  static const String baseUrl = ApiConfig.baseUrl;

  Future<void> addRecipeToDiary({
    required String accessToken,
    required int recipeId,
    required double servings,
    required String mealType,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/recipes/$recipeId/log'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'servings': servings,
        'meal_type': mealType,
      }),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 201) return;
    if (response.statusCode == 401) {
      throw Exception('Your session has expired. Please log in again.');
    }
    String detail = 'Could not add recipe (HTTP ${response.statusCode}).';
    try {
      final parsed = jsonDecode(response.body);
      if (parsed is Map && parsed['detail'] is String) {
        detail = parsed['detail'] as String;
      }
    } catch (_) {
      // Preserve the HTTP status when the server does not send JSON.
    }
    throw Exception(detail);
  }
}
