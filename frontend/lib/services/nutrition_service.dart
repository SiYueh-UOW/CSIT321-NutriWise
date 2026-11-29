import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Daily targets returned by FastAPI. These are user-specific database goals.
class NutritionGoals {
  final int calories;
  final int proteinG;
  final int waterMl;
  final double? omega3G;
  final double? omega6G;

  const NutritionGoals({
    required this.calories,
    required this.proteinG,
    required this.waterMl,
    required this.omega3G,
    required this.omega6G,
  });

  factory NutritionGoals.fromJson(Map<String, dynamic> json) {
    return NutritionGoals(
      calories: (json['calories'] as num).toInt(),
      proteinG: (json['protein_g'] as num).toInt(),
      waterMl: (json['water_ml'] as num).toInt(),
      omega3G: (json['omega3_g'] as num?)?.toDouble(),
      omega6G: (json['omega6_g'] as num?)?.toDouble(),
    );
  }
}

/// Backend-calculated nutrient totals for one local calendar day.
class DailyNutritionSummary {
  final DateTime day;
  final double caloriesKcal;
  final double proteinG;
  final double omega3G;
  final double omega6G;
  final int waterMl;
  final NutritionGoals goals;
  final List<MapEntry<String, double>> omega3Sources;
  final List<MapEntry<String, double>> omega6Sources;

  const DailyNutritionSummary({
    required this.day,
    required this.caloriesKcal,
    required this.proteinG,
    required this.omega3G,
    required this.omega6G,
    required this.waterMl,
    required this.goals,
    required this.omega3Sources,
    required this.omega6Sources,
  });

  static List<MapEntry<String, double>> _sources(dynamic raw) {
    if (raw is! List) return [];
    return raw.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      return MapEntry(
        map['food_name'] as String,
        (map['grams'] as num).toDouble(),
      );
    }).toList();
  }

  factory DailyNutritionSummary.fromJson(Map<String, dynamic> json) {
    return DailyNutritionSummary(
      day: DateTime.parse(json['day'] as String),
      caloriesKcal: (json['calories_kcal'] as num).toDouble(),
      proteinG: (json['protein_g'] as num).toDouble(),
      omega3G: (json['omega3_g'] as num).toDouble(),
      omega6G: (json['omega6_g'] as num).toDouble(),
      waterMl: (json['water_ml'] as num).toInt(),
      goals: NutritionGoals.fromJson(
        Map<String, dynamic>.from(json['goals'] as Map),
      ),
      omega3Sources: _sources(json['omega3_sources']),
      omega6Sources: _sources(json['omega6_sources']),
    );
  }
}

class NutritionService {
  static const String baseUrl = ApiConfig.baseUrl;

  /// Uses APP_TIMEZONE on the FastAPI server to determine 'today'.
  Future<DailyNutritionSummary> getTodaySummary(String accessToken) async {
    final response = await http.get(
      Uri.parse('$baseUrl/summary'),
      headers: {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception(
        'Cannot load nutrition summary: HTTP ${response.statusCode}',
      );
    }

    final payload = Map<String, dynamic>.from(
      jsonDecode(response.body) as Map,
    );
    return DailyNutritionSummary.fromJson(payload);
  }
}
