import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// A user account returned by the ADMIN-protected /admin/users endpoint.
class AdminRegisteredUser {
  final int id;
  final String fullName;
  final String email;
  final String status;
  final String roleName;
  final DateTime? createdAt;

  const AdminRegisteredUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.status,
    required this.roleName,
    required this.createdAt,
  });

  factory AdminRegisteredUser.fromJson(Map<String, dynamic> json) {
    final dateText = json['created_at'] as String?;
    return AdminRegisteredUser(
      id: (json['id'] as num).toInt(),
      fullName: (json['full_name'] as String? ?? '').trim(),
      email: json['email'] as String? ?? '',
      status: json['status'] as String? ?? 'UNKNOWN',
      roleName: json['role_name'] as String? ?? '',
      createdAt: dateText == null ? null : DateTime.tryParse(dateText),
    );
  }

  String get displayName => fullName.isEmpty ? email : fullName;
}

class AdminRegisteredUsersPage {
  final List<AdminRegisteredUser> items;
  final int total;

  const AdminRegisteredUsersPage({required this.items, required this.total});

  factory AdminRegisteredUsersPage.fromJson(Map<String, dynamic> json) {
    return AdminRegisteredUsersPage(
      items: (json['items'] as List<dynamic>? ?? [])
          .map((entry) => AdminRegisteredUser.fromJson(
                Map<String, dynamic>.from(entry as Map),
              ))
          .toList(),
      total: (json['total'] as num).toInt(),
    );
  }
}

class AdminRegisteredUsersSummary {
  final int total;
  final int newLast7Days;
  final int suspended;

  const AdminRegisteredUsersSummary({
    required this.total,
    required this.newLast7Days,
    required this.suspended,
  });

  factory AdminRegisteredUsersSummary.fromJson(Map<String, dynamic> json) {
    return AdminRegisteredUsersSummary(
      total: (json['total'] as num).toInt(),
      newLast7Days: (json['new_last_7_days'] as num).toInt(),
      suspended: (json['suspended'] as num).toInt(),
    );
  }
}

class AdminRegisteredUsersService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String accessToken) => {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
      };

  Future<Map<String, dynamic>> _getJson(Uri uri, String accessToken) async {
    final response = await http
        .get(uri, headers: _headers(accessToken))
        .timeout(const Duration(seconds: 12));

    if (response.statusCode == 401) {
      throw Exception('Session expired. Please log in again.');
    }
    if (response.statusCode == 403) {
      throw Exception('Administrator access required. Log in with an ADMIN account.');
    }
    if (response.statusCode != 200) {
      throw Exception('Could not load registered users (HTTP ${response.statusCode}).');
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<AdminRegisteredUsersSummary> getSummary(String accessToken) async {
    final data = await _getJson(
      Uri.parse('$baseUrl/admin/users/summary'),
      accessToken,
    );
    return AdminRegisteredUsersSummary.fromJson(data);
  }

  Future<AdminRegisteredUsersPage> getUsers(
    String accessToken, {
    int limit = 50,
    int offset = 0,
    String? query,
  }) async {
    final search = query?.trim() ?? '';
    final params = <String, String>{
      'limit': '$limit',
      'offset': '$offset',
      if (search.isNotEmpty) 'q': search,
    };
    final data = await _getJson(
      Uri.parse('$baseUrl/admin/users').replace(queryParameters: params),
      accessToken,
    );
    return AdminRegisteredUsersPage.fromJson(data);
  }
}
