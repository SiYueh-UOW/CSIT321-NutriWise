import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class AdminSettingsService {
  Map<String, String> _headers(String jwt) => {
    'Authorization': 'Bearer $jwt',
    'Content-Type': 'application/json',
  };

  void _check(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    String detail = 'Request failed (HTTP ${response.statusCode})';
    try {
      final data = jsonDecode(response.body);
      if (data is Map && data['detail'] is String) detail = data['detail'];
    } catch (_) {}
    throw Exception(detail);
  }

  Future<Map<String, dynamic>> getPreferences(String token) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/notification-preferences'),
      headers: _headers(token),
    ).timeout(const Duration(seconds: 15));
    _check(response);
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<void> setPreferences(String token, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/notification-preferences'),
      headers: _headers(token), body: jsonEncode(data),
    ).timeout(const Duration(seconds: 15));
    _check(response);
  }

  Future<Map<String, Map<String, dynamic>>> getExternalConfigs(String token) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/external-api-config'),
      headers: _headers(token),
    ).timeout(const Duration(seconds: 15));
    _check(response);
    return {
      for (final item in jsonDecode(response.body) as List)
        (item as Map)['service_name'].toString(): Map<String, dynamic>.from(item)
    };
  }

  Future<void> setExternalConfig(String token, String service, {
    required String baseUrl, required String? apiKeyEnvVar, required bool enabled,
  }) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/external-api-config/$service'),
      headers: _headers(token),
      body: jsonEncode({
        'base_url': baseUrl,
        'api_key_env_var': apiKeyEnvVar?.trim().isEmpty == true ? null : apiKeyEnvVar,
        'is_enabled': enabled,
      }),
    ).timeout(const Duration(seconds: 15));
    _check(response);
  }
}
