import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// One event that actually exists in the MySQL audit_logs table.
/// These records are not synthesized from current account/food state.
class AdminSystemActivity {
  final int id;
  final int? actorUserId;
  final String action;
  final String? entityType;
  final int? entityId;
  final String? description;
  final DateTime? createdAt;

  const AdminSystemActivity({
    required this.id,
    required this.actorUserId,
    required this.action,
    required this.entityType,
    required this.entityId,
    required this.description,
    required this.createdAt,
  });

  factory AdminSystemActivity.fromJson(Map<String, dynamic> json) {
    final timestamp = json['created_at'] as String?;
    return AdminSystemActivity(
      id: (json['id'] as num).toInt(),
      actorUserId: (json['actor_user_id'] as num?)?.toInt(),
      action: json['action'] as String? ?? '',
      entityType: json['entity_type'] as String?,
      entityId: (json['entity_id'] as num?)?.toInt(),
      description: json['description'] as String?,
      createdAt: timestamp == null ? null : DateTime.tryParse(timestamp),
    );
  }

  String get displayText {
    final details = description?.trim();
    if (details != null && details.isNotEmpty) return details;
    if (action.isEmpty) return 'Recorded system event';
    final normalized = action.replaceAll('_', ' ').toLowerCase();
    return '${normalized[0].toUpperCase()}${normalized.substring(1)}';
  }

  String get metadata {
    final parts = <String>[];
    if (entityType != null && entityType!.trim().isNotEmpty) {
      parts.add(entityId == null ? entityType! : '$entityType #$entityId');
    }
    if (actorUserId != null) parts.add('Performed by user #$actorUserId');
    return parts.join('  ·  ');
  }

  /// Date/time from the database; avoid misleading guessed "minutes ago".
  String get timeLabel {
    final date = createdAt;
    if (date == null) return 'Time unavailable';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} ${date.year}, $h:$m';
  }

  bool get isWarning {
    final name = action.toUpperCase();
    return name.contains('FAILED') ||
        name.contains('ERROR') ||
        name.contains('DELETE') ||
        name.contains('SUSPEND');
  }
}

class AdminSystemActivityPage {
  final List<AdminSystemActivity> items;
  final int total;
  final int limit;
  final int offset;

  const AdminSystemActivityPage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  factory AdminSystemActivityPage.fromJson(Map<String, dynamic> json) =>
      AdminSystemActivityPage(
        items: (json['items'] as List<dynamic>? ?? [])
            .map((item) => AdminSystemActivity.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ))
            .toList(),
        total: (json['total'] as num).toInt(),
        limit: (json['limit'] as num).toInt(),
        offset: (json['offset'] as num).toInt(),
      );
}

class AdminSystemActivityService {
  static const String baseUrl = ApiConfig.baseUrl;

  Future<AdminSystemActivityPage> getActivities(
    String accessToken, {
    String? query,
    int limit = 30,
    int offset = 0,
  }) async {
    final url = Uri.parse('$baseUrl/admin/system-activity').replace(
      queryParameters: {
        'limit': '$limit',
        'offset': '$offset',
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final response = await http.get(
      url,
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode == 401) {
      throw Exception('Session expired. Please log in again.');
    }
    if (response.statusCode == 403) {
      throw Exception('Administrator access required.');
    }
    if (response.statusCode != 200) {
      throw Exception('Could not load system activity (HTTP ${response.statusCode}).');
    }

    final json = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    return AdminSystemActivityPage.fromJson(json);
  }
}
