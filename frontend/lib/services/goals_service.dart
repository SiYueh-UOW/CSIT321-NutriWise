import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Reads and updates the signed-in user's nutrition goals in MySQL.
class GoalsService {
  static const String baseUrl = ApiConfig.baseUrl;

  Future<Map<String, dynamic>> getGoals(String accessToken) async {
    final response = await http.get(
      Uri.parse('$baseUrl/me/goals'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Could not load goals (HTTP ${response.statusCode}).');
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  /// PUT /me/goals updates today's goals and the user's dietary preferences.
  /// The backend preserves existing omega-3/omega-6 targets separately.
  Future<Map<String, dynamic>> updateGoals({
    required String accessToken,
    required int calories,
    required int proteinG,
    required int waterMl,
    required Set<String> diets,
    required Set<String> allergies,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/me/goals'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'calories': calories,
        'protein_g': proteinG,
        'water_ml': waterMl,
        'diets': diets.toList()..sort(),
        'allergies': allergies.toList()..sort(),
      }),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      var reason = 'HTTP ${response.statusCode}';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['detail'] != null) {
          reason = '$reason: ${decoded['detail']}';
        }
      } catch (_) {
        // Keep the status code when the server returned non-JSON content.
      }
      throw Exception('Could not save goals ($reason).');
    }

    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }
}
