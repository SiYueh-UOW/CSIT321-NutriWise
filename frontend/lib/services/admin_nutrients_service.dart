import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Core nutrients are fixed in the legacy schema. New definitions are
/// configurable, but not yet used by food log calculations or reports.
class AdminSupportedNutrient {
  final String id;
  final String name;
  final String unit;
  final bool required;
  final String scope;
  final bool configurable;
  final bool active;

  const AdminSupportedNutrient({
    required this.id,
    required this.name,
    required this.unit,
    required this.required,
    required this.scope,
    required this.configurable,
    required this.active,
  });

  bool get isCustom => id.startsWith('custom:');

  int? get customId => isCustom ? int.tryParse(id.substring(7)) : null;

  factory AdminSupportedNutrient.fromJson(Map<String, dynamic> json) {
    return AdminSupportedNutrient(
      id: json['id'] as String,
      name: json['name'] as String,
      unit: json['unit'] as String,
      required: json['required'] as bool? ?? false,
      scope: json['scope'] as String? ?? '',
      configurable: json['configurable'] as bool? ?? false,
      active: json['active'] as bool? ?? true,
    );
  }
}

class AdminNutrientsService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  String _message(http.Response response) {
    try {
      final payload = jsonDecode(response.body);
      if (payload is Map && payload['detail'] != null) {
        final detail = payload['detail'];
        if (detail is String) return detail;
      }
    } catch (_) {
      // Non-JSON response: use generic HTTP error.
    }
    return 'Server returned ${response.statusCode}.';
  }

  Future<List<AdminSupportedNutrient>> getSupported(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/nutrients'),
      headers: _headers(token),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception(_message(response));
    }
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded.map((entry) => AdminSupportedNutrient.fromJson(
      Map<String, dynamic>.from(entry as Map),
    )).toList();
  }

  Future<AdminSupportedNutrient> create(
    String token, {
    required String name,
    required String unit,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admin/nutrient-definitions'),
      headers: _headers(token),
      body: jsonEncode({'name': name, 'unit': unit}),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 201) {
      throw Exception(_message(response));
    }
    return AdminSupportedNutrient.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<AdminSupportedNutrient> update(
    String token,
    int id, {
    required String name,
    required bool isActive,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/admin/nutrient-definitions/$id'),
      headers: _headers(token),
      body: jsonEncode({'name': name, 'is_active': isActive}),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception(_message(response));
    }
    return AdminSupportedNutrient.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }
}
