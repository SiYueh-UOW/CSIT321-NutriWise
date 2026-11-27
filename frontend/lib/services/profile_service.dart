import 'dart:convert';
import 'package:http/http.dart' as http;

/// Reads and updates the currently authenticated user's profile.
class ProfileService {
  static const String baseUrl = 'http://127.0.0.1:8000';

  Future<Map<String, dynamic>> getProfile(String accessToken) async {
    final response = await http.get(
      Uri.parse('$baseUrl/me/profile'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Could not load profile (HTTP ${response.statusCode}).');
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<Map<String, dynamic>> updateProfile({
    required String accessToken,
    required double heightCm,
    required double weightKg,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/me/profile'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'height_cm': heightCm,
        'weight_kg': weightKg,
      }),
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Could not update profile (HTTP ${response.statusCode}).');
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }
}
