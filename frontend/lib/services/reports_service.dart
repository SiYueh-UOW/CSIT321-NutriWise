import 'dart:convert';

import 'package:http/http.dart' as http;

import 'food_log_service.dart';
import 'nutrition_service.dart';

/// One day's totals returned by GET /reports/daily-totals.
class ApiDayTotals {
  final DateTime day;
  final double caloriesKcal;
  final double proteinG;
  final double omega3G;
  final double omega6G;
  final int waterMl;

  const ApiDayTotals({
    required this.day,
    required this.caloriesKcal,
    required this.proteinG,
    required this.omega3G,
    required this.omega6G,
    required this.waterMl,
  });

  factory ApiDayTotals.fromJson(Map<String, dynamic> json) => ApiDayTotals(
        day: DateTime.parse(json['day'] as String),
        caloriesKcal: (json['calories_kcal'] as num).toDouble(),
        proteinG: (json['protein_g'] as num).toDouble(),
        omega3G: (json['omega3_g'] as num).toDouble(),
        omega6G: (json['omega6_g'] as num).toDouble(),
        waterMl: (json['water_ml'] as num).toInt(),
      );
}

class ReportsService {
  static const String baseUrl = 'http://127.0.0.1:8000';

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

  /// Historical daily summary with goals effective on that day.
  Future<DailyNutritionSummary> getSummaryForDay({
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
    return DailyNutritionSummary.fromJson(
      Map<String, dynamic>.from(jsonDecode(response.body) as Map),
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
