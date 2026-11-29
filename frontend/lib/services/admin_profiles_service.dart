import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';

/// Personal profile details available to administrators, with real MySQL data.
class AdminProfileRecord {
  final int userId;
  final String fullName;
  final String email;
  final String? dateOfBirth;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final double? bmi;
  final String accountStatus;

  const AdminProfileRecord({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.dateOfBirth,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.bmi,
    required this.accountStatus,
  });

  static double? _numOrNull(dynamic value) =>
      value is num ? value.toDouble() : null;

  factory AdminProfileRecord.fromJson(Map<String, dynamic> json) {
    return AdminProfileRecord(
      userId: (json['user_id'] as num).toInt(),
      fullName: (json['full_name'] as String? ?? '').trim(),
      email: json['email'] as String? ?? '',
      dateOfBirth: json['date_of_birth'] as String?,
      age: (json['age'] as num?)?.toInt(),
      heightCm: _numOrNull(json['height_cm']),
      weightKg: _numOrNull(json['weight_kg']),
      bmi: _numOrNull(json['bmi']),
      accountStatus: json['account_status'] as String? ?? 'UNKNOWN',
    );
  }

  String get displayName => fullName.isEmpty ? email : fullName;
  static String _measurement(double? value) {
    if (value == null) return 'Not provided';
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  UserProfile toRouteProfile() => UserProfile(
        id: '$userId',
        fullName: displayName,
        email: email,
        age: age?.toString() ?? 'Not provided',
        heightCm: _measurement(heightCm),
        weightKg: _measurement(weightKg),
        bmi: bmi?.toStringAsFixed(1) ?? 'Not provided',
      );
}

class AdminProfilesPage {
  final List<AdminProfileRecord> items;
  final int total;
  const AdminProfilesPage({required this.items, required this.total});

  factory AdminProfilesPage.fromJson(Map<String, dynamic> json) {
    return AdminProfilesPage(
      items: (json['items'] as List<dynamic>? ?? [])
          .map((entry) => AdminProfileRecord.fromJson(
                Map<String, dynamic>.from(entry as Map),
              ))
          .toList(),
      total: (json['total'] as num).toInt(),
    );
  }
}

class AdminEligibleProfileAccount {
  final int userId;
  final String email;
  final String fullName;

  const AdminEligibleProfileAccount({
    required this.userId,
    required this.email,
    required this.fullName,
  });

  factory AdminEligibleProfileAccount.fromJson(Map<String, dynamic> json) =>
      AdminEligibleProfileAccount(
        userId: (json['user_id'] as num).toInt(),
        email: json['email'] as String? ?? '',
        fullName: json['full_name'] as String? ?? '',
      );

  String get label => fullName.trim().isEmpty ? email : '$fullName ($email)';
}

class AdminProfilesService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  Future<Map<String, dynamic>> _getJson(Uri uri, String token) async {
    final response = await http
        .get(uri, headers: _headers(token))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) {
      throw Exception('Session expired. Please log in again.');
    }
    if (response.statusCode == 403) {
      throw Exception('Administrator access is required.');
    }
    if (response.statusCode != 200) {
      throw Exception('Could not load user profiles (HTTP ${response.statusCode}).');
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<AdminProfilesPage> getProfiles(
    String accessToken, {
    int limit = 50,
    int offset = 0,
    String? query,
  }) async {
    final params = <String, String>{
      'limit': '$limit',
      'offset': '$offset',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final data = await _getJson(
      Uri.parse('$baseUrl/admin/profiles').replace(queryParameters: params),
      accessToken,
    );
    return AdminProfilesPage.fromJson(data);
  }

  Future<AdminProfileRecord> getProfile(String accessToken, int userId) async {
    final data = await _getJson(Uri.parse('$baseUrl/admin/profiles/$userId'), accessToken);
    return AdminProfileRecord.fromJson(data);
  }

  /// Returns users who already have accounts but need their personal details
  /// initialized. Do not use this endpoint for creating new user accounts.
  Future<List<AdminEligibleProfileAccount>> getEligibleAccounts(
    String accessToken,
  ) async {
    final uri = Uri.parse('$baseUrl/admin/profiles/eligible-accounts');
    final response = await http.get(uri, headers: _headers(accessToken))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response));
    }
    return (jsonDecode(response.body) as List<dynamic>)
        .map((item) => AdminEligibleProfileAccount.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }

  Future<AdminProfileRecord> createProfile(
    String accessToken, {
    required int userId,
    required String fullName,
    required String dateOfBirth,
    required double heightCm,
    required double weightKg,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admin/profiles'),
      headers: {
        ..._headers(accessToken),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'user_id': userId,
        'full_name': fullName.trim(),
        'date_of_birth': dateOfBirth,
        'height_cm': heightCm,
        'weight_kg': weightKg,
      }),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 201) {
      throw Exception(_errorMessage(response));
    }
    return AdminProfileRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  /// Edit an existing profile. A null argument omits that property (PATCH).
  Future<AdminProfileRecord> updateProfile(
    String accessToken, {
    required int userId,
    String? fullName,
    String? dateOfBirth,
    double? heightCm,
    double? weightKg,
  }) async {
    final update = <String, dynamic>{
      if (fullName != null) 'full_name': fullName.trim(),
      if (dateOfBirth != null) 'date_of_birth': dateOfBirth,
      if (heightCm != null) 'height_cm': heightCm,
      if (weightKg != null) 'weight_kg': weightKg,
    };
    if (update.isEmpty) throw Exception('No profile changes were provided.');
    final response = await http.patch(
      Uri.parse('$baseUrl/admin/profiles/$userId'),
      headers: {..._headers(accessToken), 'Content-Type': 'application/json'},
      body: jsonEncode(update),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_errorMessage(response));
    return AdminProfileRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  String _errorMessage(http.Response response) {
    if (response.statusCode == 401) {
      return 'Session expired. Please log in again.';
    }
    if (response.statusCode == 403) {
      return 'Administrator permission required, or the selected user is ineligible.';
    }
    try {
      final payload = jsonDecode(response.body);
      if (payload is Map && payload['detail'] is String) {
        return payload['detail'] as String;
      }
      if (payload is Map && payload['detail'] is List && (payload['detail'] as List).isNotEmpty) {
        final issue = (payload['detail'] as List).first;
        if (issue is Map && issue['msg'] != null) {
          return issue['msg'].toString();
        }
      }
    } catch (_) {
      // A network gateway may return a non-JSON failure response.
    }
    return 'Profile request failed (HTTP ${response.statusCode}).';
  }

}
