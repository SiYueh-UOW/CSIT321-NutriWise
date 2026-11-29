import '../config/api_config.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Goal targets configured by the app user, in the nutrient's original unit.
/// Empty/NULL target means that no target is configured, NOT a zero target.
class ApiCustomNutrientGoal {
  final int nutrientId;
  final String code;
  final String name;
  final String unit;
  final bool isActive;
  final double? targetAmount;

  const ApiCustomNutrientGoal({
    required this.nutrientId,
    required this.code,
    required this.name,
    required this.unit,
    required this.isActive,
    required this.targetAmount,
  });

  factory ApiCustomNutrientGoal.fromJson(Map<String, dynamic> json) =>
      ApiCustomNutrientGoal(
        nutrientId: (json['nutrient_id'] as num).toInt(),
        code: json['code'] as String? ?? '',
        name: json['name'] as String? ?? '',
        unit: json['unit'] as String? ?? '',
        isActive: json['is_active'] as bool? ?? true,
        targetAmount: json['target_amount'] == null
            ? null
            : (json['target_amount'] as num).toDouble(),
      );
}

class CustomNutrientGoalsService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  String _message(http.Response response) {
    var reason = 'HTTP ${response.statusCode}';
    try {
      final body = jsonDecode(response.body);
      if (body is Map && body['detail'] != null) {
        reason += ': ${body['detail']}';
      }
    } catch (_) {
      // The status code is still useful if the backend returned HTML.
    }
    return reason;
  }

  List<ApiCustomNutrientGoal> _parse(String body) {
    final decoded = jsonDecode(body) as List<dynamic>;
    return decoded
        .map((item) => ApiCustomNutrientGoal.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  Future<List<ApiCustomNutrientGoal>> getGoals(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/me/custom-nutrient-goals'),
      headers: _headers(token),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Could not load custom goals (${_message(response)}).');
    }
    return _parse(response.body);
  }

  /// Partial upsert for the given nutrient IDs. Null clears an existing goal.
  Future<List<ApiCustomNutrientGoal>> saveGoals({
    required String accessToken,
    required Map<int, double?> targets,
  }) async {
    if (targets.isEmpty) return getGoals(accessToken);
    final response = await http.put(
      Uri.parse('$baseUrl/me/custom-nutrient-goals'),
      headers: _headers(accessToken),
      body: jsonEncode({
        'values': [
          for (final entry in targets.entries)
            {'nutrient_id': entry.key, 'target_amount': entry.value},
        ],
      }),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Could not save custom goals (${_message(response)}).');
    }
    return _parse(response.body);
  }
}
