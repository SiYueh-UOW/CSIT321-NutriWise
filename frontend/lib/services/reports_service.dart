import '../config/api_config.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'food_log_service.dart';
import 'nutrition_service.dart';
import 'custom_nutrient_goals_service.dart';

/// One custom nutrient measured from saved food-log snapshots.
/// Coverage can be partial: a missing food-log measurement is NOT zero.
class ApiCustomNutrientTotal {
  final int nutrientId;
  final String code;
  final String name;
  final String unit;
  final double amount;
  final bool isActive;
  final int recordedFoodLogs;
  final int totalFoodLogs;

  const ApiCustomNutrientTotal({
    required this.nutrientId,
    required this.code,
    required this.name,
    required this.unit,
    required this.amount,
    required this.isActive,
    required this.recordedFoodLogs,
    required this.totalFoodLogs,
  });

  factory ApiCustomNutrientTotal.fromJson(Map<String, dynamic> json) =>
      ApiCustomNutrientTotal(
        nutrientId: (json['nutrient_id'] as num).toInt(),
        code: json['code'] as String,
        name: json['name'] as String,
        unit: json['unit'] as String,
        amount: (json['amount'] as num).toDouble(),
        isActive: json['is_active'] as bool,
        recordedFoodLogs: (json['recorded_food_logs'] as num).toInt(),
        totalFoodLogs: (json['total_food_logs'] as num).toInt(),
      );
}

/// Both the legacy daily summary and its new custom totals from ONE request.
class ApiDetailedSummary {
  final DailyNutritionSummary summary;
  final List<ApiCustomNutrientTotal> customNutrients;
  final List<ApiCustomNutrientGoal> customNutrientGoals;
  final int foodLogCount;

  const ApiDetailedSummary({
    required this.summary,
    required this.customNutrients,
    required this.customNutrientGoals,
    required this.foodLogCount,
  });
}

List<ApiCustomNutrientTotal> _parseCustomNutrients(dynamic value) {
  if (value is! List) return const [];
  return value.map((item) => ApiCustomNutrientTotal.fromJson(
    Map<String, dynamic>.from(item as Map),
  )).toList();
}

/// One day's totals returned by GET /reports/daily-totals.
class ApiDayTotals {
  final DateTime day;
  final double caloriesKcal;
  final double proteinG;
  final double omega3G;
  final double omega6G;
  final int waterMl;
  final int foodLogCount;
  final List<ApiCustomNutrientTotal> customNutrients;

  const ApiDayTotals({
    required this.day,
    required this.caloriesKcal,
    required this.proteinG,
    required this.omega3G,
    required this.omega6G,
    required this.waterMl,
    required this.foodLogCount,
    required this.customNutrients,
  });

  factory ApiDayTotals.fromJson(Map<String, dynamic> json) => ApiDayTotals(
        day: DateTime.parse(json['day'] as String),
        caloriesKcal: (json['calories_kcal'] as num).toDouble(),
        proteinG: (json['protein_g'] as num).toDouble(),
        omega3G: (json['omega3_g'] as num).toDouble(),
        omega6G: (json['omega6_g'] as num).toDouble(),
        waterMl: (json['water_ml'] as num).toInt(),
        foodLogCount: (json['food_log_count'] as num?)?.toInt() ?? 0,
        customNutrients: _parseCustomNutrients(json['custom_nutrients']),
      );
}

class ReportsService {
  static const String baseUrl = ApiConfig.baseUrl;

  static String formatDay(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  Map<String, String> _headers(String accessToken) => {
        'Authorization': 'Bearer $accessToken',
        'Accept': 'application/json',
      };

  /// Fetches actual MySQL totals. The backend includes days with no logs.
  Future<List<ApiDayTotals>> getDailyTotals({
    required String accessToken,
    required DateTime start,
    required DateTime end,
  }) async {
    final url = Uri.parse('$baseUrl/reports/daily-totals').replace(
      queryParameters: {
        'start': formatDay(start),
        'end': formatDay(end),
      },
    );
    final response = await http.get(url, headers: _headers(accessToken))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Unable to load reports (HTTP ${response.statusCode}).');
    }
    final raw = jsonDecode(response.body) as List<dynamic>;
    return raw.map((item) => ApiDayTotals.fromJson(
      Map<String, dynamic>.from(item as Map),
    )).toList();
  }

  /// Existing API remains compatible with callers that only need fixed totals.
  Future<DailyNutritionSummary> getSummaryForDay({
    required String accessToken,
    required DateTime day,
  }) async => (await getDetailedSummaryForDay(
        accessToken: accessToken, day: day,
      )).summary;

  /// Fetch daily summary and custom nutrient totals together, one request.
  Future<ApiDetailedSummary> getDetailedSummaryForDay({
    required String accessToken,
    required DateTime day,
  }) async {
    final url = Uri.parse('$baseUrl/summary').replace(
      queryParameters: {'day': formatDay(day)},
    );
    final response = await http.get(url, headers: _headers(accessToken))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Unable to load daily summary (HTTP ${response.statusCode}).');
    }
    final body = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    return ApiDetailedSummary(
      summary: DailyNutritionSummary.fromJson(body),
      customNutrients: _parseCustomNutrients(body['custom_nutrients']),
      customNutrientGoals: (body['custom_nutrient_goals'] as List<dynamic>? ?? [])
          .map((item) => ApiCustomNutrientGoal.fromJson(
                Map<String, dynamic>.from(item as Map),
              ))
          .toList(),
      foodLogCount: (body['food_log_count'] as num?)?.toInt() ?? 0,
    );
  }

  /// Fetches that day's food diary for the meal breakdown.
  Future<List<ApiFoodLog>> getLogsForDay({
    required String accessToken,
    required DateTime day,
  }) async {
    final url = Uri.parse('$baseUrl/food-logs').replace(
      queryParameters: {'day': formatDay(day)},
    );
    final response = await http.get(url, headers: _headers(accessToken))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Unable to load daily logs (HTTP ${response.statusCode}).');
    }
    final raw = jsonDecode(response.body) as List<dynamic>;
    return raw.map((item) => ApiFoodLog.fromJson(
      Map<String, dynamic>.from(item as Map),
    )).toList();
  }

  /// Retrieve every food entry within an inclusive date range in one call.
  /// This is used by weekly history to count logged food entries per day.
  Future<List<ApiFoodLog>> getLogsForRange({
    required String accessToken,
    required DateTime start,
    required DateTime end,
  }) async {
    final url = Uri.parse('$baseUrl/food-logs').replace(
      queryParameters: {
        'start': formatDay(start),
        'end': formatDay(end),
      },
    );
    final response = await http.get(url, headers: _headers(accessToken))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Unable to load history logs (HTTP ${response.statusCode}).');
    }
    final raw = jsonDecode(response.body) as List<dynamic>;
    return raw.map((item) => ApiFoodLog.fromJson(
      Map<String, dynamic>.from(item as Map),
    )).toList();
  }
}
