import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Read-only statistics and audit events returned by GET /admin/dashboard.
class AdminDashboardStats {
  final int totalUsers;
  final int newLast7Days;
  final int activeAccounts;
  final int suspendedAccounts;
  final int foodRecords;
  final int recipeRecords;
  final List<AdminRecentActivity> recentActivity;

  const AdminDashboardStats({
    required this.totalUsers,
    required this.newLast7Days,
    required this.activeAccounts,
    required this.suspendedAccounts,
    required this.foodRecords,
    required this.recipeRecords,
    required this.recentActivity,
  });

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) {
    int number(String key) => (json[key] as num).toInt();
    return AdminDashboardStats(
      totalUsers: number('total_users'),
      newLast7Days: number('new_last_7_days'),
      activeAccounts: number('active_accounts'),
      suspendedAccounts: number('suspended_accounts'),
      foodRecords: number('food_records'),
      recipeRecords: number('recipe_records'),
      recentActivity: (json['recent_activity'] as List<dynamic>? ?? [])
          .map((item) => AdminRecentActivity.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
    );
  }
}

class AdminRecentActivity {
  final String action;
  final String? entityType;
  final String? description;
  final DateTime? createdAt;

  const AdminRecentActivity({
    required this.action,
    required this.entityType,
    required this.description,
    required this.createdAt,
  });

  factory AdminRecentActivity.fromJson(Map<String, dynamic> json) {
    final dateText = json['created_at'] as String?;
    return AdminRecentActivity(
      action: json['action'] as String? ?? '',
      entityType: json['entity_type'] as String?,
      description: json['description'] as String?,
      createdAt: dateText == null ? null : DateTime.tryParse(dateText),
    );
  }

  String get label {
    if (description != null && description!.trim().isNotEmpty) {
      return description!.trim();
    }
    final actionText = action.replaceAll('_', ' ').toLowerCase();
    final normalized = actionText.isEmpty
        ? 'Recorded action'
        : '${actionText[0].toUpperCase()}${actionText.substring(1)}';
    return entityType == null || entityType!.trim().isEmpty
        ? normalized
        : '$normalized · $entityType';
  }

  String get dateLabel {
    if (createdAt == null) return 'Date unavailable';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final d = createdAt!;
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

class AdminDashboardService {
  // Development only. Keep in sync with other NutriWise API services.
  static const String baseUrl = ApiConfig.baseUrl;

  Future<AdminDashboardStats> getDashboard(String accessToken) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/dashboard'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    ).timeout(const Duration(seconds: 12));

    if (response.statusCode == 401) {
      throw Exception('Session expired. Please log in again.');
    }
    if (response.statusCode == 403) {
      throw Exception('Administrator access required.');
    }
    if (response.statusCode != 200) {
      throw Exception('Could not load dashboard (HTTP ${response.statusCode}).');
    }

    final data = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    return AdminDashboardStats.fromJson(data);
  }
}
