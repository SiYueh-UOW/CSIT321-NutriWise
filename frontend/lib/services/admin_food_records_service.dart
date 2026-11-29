import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';

/// A real food catalogue entry from the NutriWise foods table.
/// Status/flagging is deliberately absent: the current DB has no such field.
class AdminFoodRecord {
  final int id;
  final String name;
  final String? brand;
  final String source;
  final double servingSize;
  final String servingUnit;
  final double caloriesKcal;
  final double proteinG;
  final double? fatG;
  final double? omega3G;
  final double? omega6G;

  const AdminFoodRecord({
    required this.id,
    required this.name,
    required this.brand,
    required this.source,
    required this.servingSize,
    required this.servingUnit,
    required this.caloriesKcal,
    required this.proteinG,
    required this.fatG,
    required this.omega3G,
    required this.omega6G,
  });

  static double _number(dynamic value) =>
      value is num ? value.toDouble() : double.parse(value.toString());

  static double? _nullableNumber(dynamic value) =>
      value == null ? null : _number(value);

  factory AdminFoodRecord.fromJson(Map<String, dynamic> json) {
    return AdminFoodRecord(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String?,
      source: json['source'] as String? ?? '',
      servingSize: _number(json['default_serving_size']),
      servingUnit: json['serving_unit'] as String? ?? '',
      caloriesKcal: _number(json['calories_kcal']),
      proteinG: _number(json['protein_g']),
      fatG: _nullableNumber(json['fat_g']),
      omega3G: _nullableNumber(json['omega3_g']),
      omega6G: _nullableNumber(json['omega6_g']),
    );
  }

  String get sourceLabel {
    switch (source) {
      case 'API':
        return 'Food API';
      case 'MANUAL':
        return 'User submitted';
      case 'ADMIN':
        return 'Admin added';
      default:
        return source;
    }
  }

  static String displayNumber(double value, {int maxDecimals = 2}) {
    var text = value.toStringAsFixed(maxDecimals);
    if (text.contains('.')) {
      text = text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return text;
  }

  FoodRecord toRouteArgument() => FoodRecord(
        id: id.toString(),
        name: name,
        kcal: displayNumber(caloriesKcal),
        protein: displayNumber(proteinG, maxDecimals: 3),
        source: sourceLabel,
        status: 'Not tracked',
      );
}

class AdminFoodRecordsPage {
  final List<AdminFoodRecord> items;
  final int total;
  const AdminFoodRecordsPage({required this.items, required this.total});

  factory AdminFoodRecordsPage.fromJson(Map<String, dynamic> json) {
    return AdminFoodRecordsPage(
      items: (json['items'] as List<dynamic>? ?? [])
          .map((entry) => AdminFoodRecord.fromJson(
                Map<String, dynamic>.from(entry as Map),
              ))
          .toList(),
      total: (json['total'] as num).toInt(),
    );
  }
}

class AdminFoodRecordsService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  Future<AdminFoodRecordsPage> getFoods(
    String token, {
    String? query,
    int limit = 50,
    int offset = 0,
  }) async {
    final params = <String, String>{
      'limit': '$limit',
      'offset': '$offset',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final uri = Uri.parse('$baseUrl/admin/food-records')
        .replace(queryParameters: params);
    final response = await http.get(uri, headers: _headers(token))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_errorMessage(response));
    return AdminFoodRecordsPage.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<AdminFoodRecord> getFood(String token, int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/food-records/$id'),
      headers: _headers(token),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_errorMessage(response));
    return AdminFoodRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<AdminFoodRecord> updateFood(
    String token, {
    required int id,
    required String name,
    required double caloriesKcal,
    required double proteinG,
    required double? omega3G,
    required double? omega6G,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/admin/food-records/$id'),
      headers: {..._headers(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name.trim(),
        'calories_kcal': caloriesKcal,
        'protein_g': proteinG,
        'omega3_g': omega3G,
        'omega6_g': omega6G,
      }),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_errorMessage(response));
    return AdminFoodRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  /// Update nutrition only: leave the food name, serving size and source intact.
  /// Blank optional fields are sent as JSON null (unknown, not zero).
  Future<AdminFoodRecord> updateNutrition(
    String token, {
    required int id,
    required double caloriesKcal,
    required double proteinG,
    required double? fatG,
    required double? omega3G,
    required double? omega6G,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/admin/food-records/$id'),
      headers: {..._headers(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'calories_kcal': caloriesKcal,
        'protein_g': proteinG,
        'fat_g': fatG,
        'omega3_g': omega3G,
        'omega6_g': omega6G,
      }),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_errorMessage(response));
    return AdminFoodRecord.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
    );
  }

  Future<void> deleteFood(String token, int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/food-records/$id'),
      headers: _headers(token),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 204) throw Exception(_errorMessage(response));
  }

  String _errorMessage(http.Response response) {
    if (response.statusCode == 401) {
      return 'Session expired. Please log in again.';
    }
    if (response.statusCode == 403) {
      return 'Administrator permission is required.';
    }
    try {
      final data = jsonDecode(response.body);
      if (data is Map && data['detail'] is String) {
        return data['detail'] as String;
      }
      if (data is Map && data['detail'] is List && (data['detail'] as List).isNotEmpty) {
        final first = (data['detail'] as List).first;
        if (first is Map && first['msg'] != null) {
          return first['msg'].toString();
        }
      }
    } catch (_) {
      // API might return an HTML error page or empty body.
    }
    return 'Food request failed (HTTP ${response.statusCode}).';
  }
}
