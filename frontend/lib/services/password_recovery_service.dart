import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class PasswordRecoveryService {
  Future<void> _post(String path, Map<String, dynamic> body) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200 && response.statusCode != 204) {
      String message = 'Request failed (HTTP ${response.statusCode})';
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['detail'] is String) message = data['detail'];
      } catch (_) {}
      throw Exception(message);
    }
  }

  Future<void> sendCode(String email) => _post('forgot-password', {'email': email.trim()});
  Future<void> verify(String email, String code) => _post(
      'verify-reset-code', {'email': email.trim(), 'code': code});
  Future<void> reset(String email, String code, String password) => _post(
      'reset-password', {'email': email.trim(), 'code': code, 'new_password': password});
}
