import '../config/api_config.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Reads and updates the currently authenticated user's profile.
class ProfileService {
  static const String baseUrl = ApiConfig.baseUrl;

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

  /// Update the signed-in user's full profile using partial fields.
  /// A null value for date_of_birth explicitly clears the saved birth date.
  Future<Map<String, dynamic>> updateFullProfile({
    required String accessToken,
    required String displayName,
    double? heightCm,
    double? weightKg,
    DateTime? dateOfBirth,
  }) async {
    final body = <String, dynamic>{
      'display_name': displayName.trim(),
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'date_of_birth': dateOfBirth == null
          ? null
          : '${dateOfBirth.year.toString().padLeft(4, '0')}-${dateOfBirth.month.toString().padLeft(2, '0')}-${dateOfBirth.day.toString().padLeft(2, '0')}',
    };
    final response = await http.put(
      Uri.parse('$baseUrl/me/profile'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      String detail = 'Could not save profile (HTTP ${response.statusCode}).';
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['detail'] is String) {
          detail = data['detail'] as String;
        }
      } catch (_) {
        // The server did not return a JSON error.
      }
      throw Exception(detail);
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  /// Update only the display name, leaving height/weight/date of birth
  /// untouched (the backend only changes fields that are actually present
  /// in the request body).
  Future<Map<String, dynamic>> updateDisplayName({
    required String accessToken,
    required String displayName,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/me/profile'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'display_name': displayName.trim()}),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      String detail = 'Could not save your name (HTTP ${response.statusCode}).';
      try {
        final data = jsonDecode(response.body);
        if (data is Map && data['detail'] is String) {
          detail = data['detail'] as String;
        }
      } catch (_) {
        // The server did not return a JSON error.
      }
      throw Exception(detail);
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
