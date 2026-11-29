import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Account security operations for the currently authenticated user.
class AccountSecurityService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  String _error(http.Response response) {
    try {
      final value = jsonDecode(response.body);
      if (value is Map && value['detail'] is String) {
        return value['detail'] as String;
      }
      if (value is Map && value['detail'] is List) {
        return 'Please check the required fields.';
      }
    } catch (_) {
      // An empty or non-JSON error response should remain actionable.
    }
    return 'The request failed (HTTP ${response.statusCode}).';
  }

  Future<void> changePassword({
    required String accessToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/me/change-password'),
      headers: _headers(accessToken),
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 204) throw Exception(_error(response));
  }

  Future<void> deleteAccount(String accessToken) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/me'),
      headers: _headers(accessToken),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 204) throw Exception(_error(response));
  }
}
