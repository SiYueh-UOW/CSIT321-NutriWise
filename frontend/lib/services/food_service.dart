import '../config/api_config.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

class FoodService {
  static const String baseUrl = ApiConfig.baseUrl;

  /// Retrieve foods from FastAPI.
  Future<List<Map<String, dynamic>>> getFoods(
    String accessToken, {
    String query = '',
  }) async {
    final url = Uri.parse('$baseUrl/foods').replace(
      queryParameters: {
        'q': query,
        'limit': '50',
      },
    );

    final response = await http
        .get(
          url,
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to retrieve foods. HTTP ${response.statusCode}: '
        '${response.body}',
      );
    }

    final data = jsonDecode(response.body) as List<dynamic>;

    return data
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}
