import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';

/// Nutrients the deployed backend currently knows how to persist.
/// These are capabilities, NOT an editable app-wide configuration table.
class AdminSupportedNutrient {
  final String id;
  final String name;
  final String unit;
  final bool required;
  final String scope;
  final bool configurable;

  const AdminSupportedNutrient({
    required this.id,
    required this.name,
    required this.unit,
    required this.required,
    required this.scope,
    required this.configurable,
  });

  factory AdminSupportedNutrient.fromJson(Map<String, dynamic> json) {
    return AdminSupportedNutrient(
      id: json['id'] as String,
      name: json['name'] as String,
      unit: json['unit'] as String,
      required: json['required'] as bool,
      scope: json['scope'] as String,
      configurable: json['configurable'] as bool? ?? false,
    );
  }

  Nutrient toRouteArgument() => Nutrient(
        id: id,
        name: name,
        unit: unit,
        required: required,
      );
}

class AdminNutrientsService {
  static const String baseUrl = 'http://127.0.0.1:8000';

  Future<List<AdminSupportedNutrient>> getSupported(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/nutrients'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      String message = 'Could not load supported nutrients (${response.statusCode}).';
      try {
        final payload = jsonDecode(response.body);
        if (payload is Map && payload['detail'] is String) {
          message = payload['detail'] as String;
        }
      } catch (_) {
        // Keep a useful generic error if the server returned non-JSON.
      }
      throw Exception(message);
    }
    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => AdminSupportedNutrient.fromJson(
              Map<String, dynamic>.from(item as Map),
            ))
        .toList();
  }
}
