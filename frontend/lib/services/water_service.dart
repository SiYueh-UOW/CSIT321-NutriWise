import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Water-intake actions; read totals from GET /summary.
class WaterService {
  static const String baseUrl = ApiConfig.baseUrl;

  Future<void> addWater({
    required String accessToken,
    required int amountMl,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/water'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'amount_ml': amountMl}),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 201) {
      throw Exception('Cannot save water intake: HTTP ${response.statusCode}');
    }
  }

  Future<void> resetTodayWater(String accessToken) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/water'),
      headers: {'Authorization': 'Bearer $accessToken'},
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 204) {
      throw Exception('Cannot reset water intake: HTTP ${response.statusCode}');
    }
  }
}
