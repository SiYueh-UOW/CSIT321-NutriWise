import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';

class AdminRecipeIngredient {
  final int foodId;
  final String foodName;
  final double quantity;
  final String unit;

  const AdminRecipeIngredient({
    required this.foodId,
    required this.foodName,
    required this.quantity,
    required this.unit,
  });

  factory AdminRecipeIngredient.fromJson(Map<String, dynamic> json) =>
      AdminRecipeIngredient(
        foodId: (json['food_id'] as num).toInt(),
        foodName: json['food_name'] as String? ?? '',
        quantity: _num(json['quantity']),
        unit: json['unit'] as String? ?? '',
      );
}

double _num(dynamic value) =>
    value is num ? value.toDouble() : double.parse(value.toString());

String _fmt(double value, {int digits = 2}) {
  var text = value.toStringAsFixed(digits);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
  return text;
}

/// Real recipe record. Review status pertains ONLY to allergen verification;
/// the database has no Flagged / moderation-queue field.
class AdminRecipeRecord {
  final int id;
  final String name;
  final String description;
  final String instructions;
  final int servings;
  final String source;
  final String? submittedBy;
  final String? submitterEmail;
  final String allergenReviewStatus;
  final double caloriesKcal;
  final double proteinG;
  final double? omega3G;
  final double? omega6G;
  final List<AdminRecipeIngredient> ingredients;

  const AdminRecipeRecord({
    required this.id,
    required this.name,
    required this.description,
    required this.instructions,
    required this.servings,
    required this.source,
    required this.submittedBy,
    required this.submitterEmail,
    required this.allergenReviewStatus,
    required this.caloriesKcal,
    required this.proteinG,
    required this.omega3G,
    required this.omega6G,
    required this.ingredients,
  });

  factory AdminRecipeRecord.fromJson(Map<String, dynamic> json) {
    final ingredientData = json['ingredients'] as List<dynamic>? ?? [];
    return AdminRecipeRecord(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      instructions: json['instructions'] as String? ?? '',
      servings: (json['servings'] as num).toInt(),
      source: json['source'] as String? ?? '',
      submittedBy: json['submitted_by'] as String?,
      submitterEmail: json['submitter_email'] as String?,
      allergenReviewStatus: json['allergen_review_status'] as String? ?? 'UNVERIFIED',
      caloriesKcal: _num(json['calories_kcal']),
      proteinG: _num(json['protein_g']),
      omega3G: json['omega3_g'] == null ? null : _num(json['omega3_g']),
      omega6G: json['omega6_g'] == null ? null : _num(json['omega6_g']),
      ingredients: ingredientData.map((v) =>
          AdminRecipeIngredient.fromJson(Map<String, dynamic>.from(v as Map)))
          .toList(),
    );
  }

  String get sourceLabel {
    if (source == 'USER') return 'User submitted';
    if (source == 'ADMIN') return 'Admin added';
    if (source == 'API') return 'Recipe API';
    return source;
  }

  String get ownerLabel => source == 'USER'
      ? (submittedBy?.isNotEmpty == true ? submittedBy! : 'Unknown user')
      : sourceLabel;

  String get ingredientSummary => ingredients.isEmpty
      ? 'No linked ingredients recorded'
      : ingredients.map((i) =>
          '${i.foodName} (${_fmt(i.quantity)} ${i.unit})').join(', ');

  String get nutrientSummary =>
      '${_fmt(caloriesKcal / servings)} kcal · '
      '${_fmt(proteinG / servings, digits: 3)}g protein per serving';

  RecipeRecord toRouteArgument() => RecipeRecord(
        id: '$id',
        name: name,
        ingredients: ingredientSummary,
        submittedBy: submittedBy,
        status: allergenReviewStatus == 'VERIFIED' ? 'Verified' : 'Unverified',
      );
}

class AdminRecipeRecordsPage {
  final List<AdminRecipeRecord> items;
  final int total;
  const AdminRecipeRecordsPage({required this.items, required this.total});

  factory AdminRecipeRecordsPage.fromJson(Map<String, dynamic> json) =>
      AdminRecipeRecordsPage(
        items: (json['items'] as List<dynamic>? ?? [])
            .map((entry) => AdminRecipeRecord.fromJson(
                  Map<String, dynamic>.from(entry as Map),
                ))
            .toList(),
        total: (json['total'] as num).toInt(),
      );
}

class AdminRecipeRecordsService {
  static const String baseUrl = ApiConfig.baseUrl;

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  Future<AdminRecipeRecordsPage> getRecipes(String token, {
    String? query,
    int limit = 50,
    int offset = 0,
  }) async {
    final uri = Uri.parse('$baseUrl/admin/recipe-records').replace(
      queryParameters: {
        'limit': '$limit',
        'offset': '$offset',
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final response = await http.get(uri, headers: _headers(token))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_errorMessage(response));
    return AdminRecipeRecordsPage.fromJson(
        Map<String, dynamic>.from(jsonDecode(response.body) as Map));
  }

  Future<AdminRecipeRecord> getRecipe(String token, int id) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/recipe-records/$id'),
      headers: _headers(token),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_errorMessage(response));
    return AdminRecipeRecord.fromJson(
        Map<String, dynamic>.from(jsonDecode(response.body) as Map));
  }

  Future<AdminRecipeRecord> updateRecipe(String token, {
    required int id,
    required String name,
    required String description,
    required String instructions,
    required int servings,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/admin/recipe-records/$id'),
      headers: {..._headers(token), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name.trim(),
        'description': description.trim(),
        'instructions': instructions.trim(),
        'servings': servings,
      }),
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception(_errorMessage(response));
    return AdminRecipeRecord.fromJson(
        Map<String, dynamic>.from(jsonDecode(response.body) as Map));
  }

  Future<void> deleteRecipe(String token, int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/admin/recipe-records/$id'),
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
      if (data is Map && data['detail'] is List &&
          (data['detail'] as List).isNotEmpty) {
        final first = (data['detail'] as List).first;
        if (first is Map && first['msg'] != null) return first['msg'].toString();
      }
    } catch (_) {}
    return 'Recipe request failed (HTTP ${response.statusCode}).';
  }
}
