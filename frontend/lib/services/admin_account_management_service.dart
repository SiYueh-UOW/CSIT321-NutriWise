import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Admin-only API operations. All requests require the current admin JWT.
class AdminAccountRole {
  final int id;
  final String name;
  final String accessType;

  const AdminAccountRole({
    required this.id,
    required this.name,
    required this.accessType,
  });

  factory AdminAccountRole.fromJson(Map<String, dynamic> json) {
    return AdminAccountRole(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String? ?? '').trim(),
      accessType: (json['access_type'] as String? ?? '').trim(),
    );
  }
}


/// The authoritative account record returned by the admin-only backend.
class AdminAccountRecord {
  final int id;
  final String fullName;
  final String email;
  final int roleId;
  final String roleName;
  final String status;

  const AdminAccountRecord({
    required this.id,
    required this.fullName,
    required this.email,
    required this.roleId,
    required this.roleName,
    required this.status,
  });

  factory AdminAccountRecord.fromJson(Map<String, dynamic> json) {
    return AdminAccountRecord(
      id: (json['id'] as num).toInt(),
      fullName: (json['full_name'] as String? ?? '').trim(),
      email: json['email'] as String? ?? '',
      roleId: (json['role_id'] as num).toInt(),
      roleName: json['role_name'] as String? ?? '',
      status: json['status'] as String? ?? 'UNKNOWN',
    );
  }
}

class AdminAccountManagementService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String accessToken) => {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  String _errorMessage(http.Response response, String action) {
    if (response.statusCode == 401) {
      return 'Session expired. Please log in again.';
    }
    // Parse the API's specific error first, including protected self-suspension.
    if (response.statusCode == 409) {
      return 'An account with this email already exists, or the details conflict with another record.';
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['detail'] is String) {
        return decoded['detail'] as String;
      }
      if (decoded is Map && decoded['detail'] is List) {
        final problems = decoded['detail'] as List;
        final messages = problems
            .whereType<Map>()
            .map((p) => '${(p['loc'] is List && (p['loc'] as List).isNotEmpty) ? (p['loc'] as List).last : 'Field'}: ${p['msg'] ?? 'Invalid value'}')
            .join('; ');
        if (messages.isNotEmpty) return messages;
      }
    } catch (_) {
      // Fallback below when a server response is not JSON.
    }
    if (response.statusCode == 403) {
      return 'Administrator access is required or this operation is forbidden.';
    }
    return '$action failed (HTTP ${response.statusCode}).';
  }

  Future<List<AdminAccountRole>> getActiveRoles(String accessToken) async {
    final response = await http
        .get(Uri.parse('$baseUrl/admin/roles'), headers: _headers(accessToken))
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response, 'Loading roles'));
    }
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .whereType<Map>()
        .where((role) => '${role['status']}'.toUpperCase() == 'ACTIVE')
        .map((role) => AdminAccountRole.fromJson(Map<String, dynamic>.from(role)))
        .toList();
  }

  Future<void> createUser(
    String accessToken, {
    required String fullName,
    required String email,
    required String password,
    required int roleId,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/admin/users'),
          headers: _headers(accessToken),
          body: jsonEncode({
            'full_name': fullName.trim(),
            'email': email.trim().toLowerCase(),
            'password': password,
            'role_id': roleId,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception(_errorMessage(response, 'Creating account'));
    }
  }


  /// Load the real account before editing; do not rely on demo route data.
  Future<AdminAccountRecord> getUser(String accessToken, int userId) async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/admin/users/$userId'),
          headers: _headers(accessToken),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response, 'Loading account'));
    }
    return AdminAccountRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  /// UA-05: update name, email and role. Does not change passwords or status.
  Future<AdminAccountRecord> updateUser(
    String accessToken,
    int userId, {
    required String fullName,
    required String email,
    required int roleId,
  }) async {
    final response = await http
        .patch(
          Uri.parse('$baseUrl/admin/users/$userId'),
          headers: _headers(accessToken),
          body: jsonEncode({
            'full_name': fullName.trim(),
            'email': email.trim().toLowerCase(),
            'role_id': roleId,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response, 'Updating account'));
    }
    return AdminAccountRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  /// UA-06: suspend an account, storing the required reason in MySQL.
  Future<AdminAccountRecord> suspendUser(
    String accessToken,
    int userId, {
    required String reason,
  }) async {
    final text = reason.trim();
    if (text.isEmpty || text.length > 500) {
      throw Exception('Enter a suspension reason (maximum 500 characters).');
    }
    final response = await http
        .post(
          Uri.parse('$baseUrl/admin/users/$userId/suspend'),
          headers: _headers(accessToken),
          body: jsonEncode({'reason': text}),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response, 'Suspending account'));
    }
    return AdminAccountRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  /// UA-07: reactivate an account. The backend verifies that its role is active.
  Future<AdminAccountRecord> reactivateUser(
    String accessToken,
    int userId,
  ) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/admin/users/$userId/reactivate'),
          headers: _headers(accessToken),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception(_errorMessage(response, 'Reactivating account'));
    }
    return AdminAccountRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  /// UA-08: permanently delete one account. Only the server can authorize this.
  /// The backend prevents deleting your own admin account and the last admin.
  Future<void> deleteUser(String accessToken, int userId) async {
    final response = await http
        .delete(
          Uri.parse('$baseUrl/admin/users/$userId'),
          headers: _headers(accessToken),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 204) {
      throw Exception(_errorMessage(response, 'Deleting account'));
    }
  }
}
