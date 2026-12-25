import 'dart:convert';

import 'package:http/http.dart' as http;
import '../config/api_config.dart';

/// Change only the signed-in admin's own password through FastAPI.
class AdminPasswordService {
  static const String baseUrl = ApiConfig.baseUrl;

  Future<void> changePassword({
    required String accessToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admin/me/change-password'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 204) return;
    String message = 'Could not change password (HTTP ${response.statusCode}).';
    try {
      final data = jsonDecode(response.body);
      if (data is Map && data['detail'] is String) {
        message = data['detail'] as String;
      } else if (data is Map && data['detail'] is List) {
        message = 'Please check the password requirements.';
      }
    } catch (_) {
      // A server error may return an empty or non-JSON response.
    }
    throw Exception(message);
  }
}
