import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/food_log_service.dart';
import '../../services/goals_service.dart';
import '../../services/reports_service.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';

/// US#39: weekly nutrition history, newest day first.
/// Loads food logs and nutrient totals from FastAPI / MySQL.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _mo = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  List<ApiDayTotals> _days = [];
  Map<String, int> _foodCountsByDay = {};
  int _calorieGoal = 2000;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final token = context.read<AuthState>().accessToken;

    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in again.';
      });
      return;
    }

    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day);
    final start = end.subtract(const Duration(days: 6));

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // One call for seven days of nutrient totals, one for the food-entry
      // counts, and one for the user's current saved calorie goal.
      final results = await Future.wait<Object>([
        ReportsService().getDailyTotals(
          accessToken: token,
          start: start,
          end: end,
        ),
        ReportsService().getLogsForRange(
          accessToken: token,
          start: start,
          end: end,
        ),
        GoalsService().getGoals(token),
      ]);

      if (!mounted) return;

      final days = List<ApiDayTotals>.from(results[0] as List<ApiDayTotals>)
        ..sort((a, b) => b.day.compareTo(a.day));
      final logs = results[1] as List<ApiFoodLog>;
      final savedGoals = results[2] as Map<String, dynamic>;

      final foodCounts = <String, int>{};
      for (final log in logs) {
        // FastAPI stores logged_at in local app time. Use the date portion
        // as returned, consistent with its report-day filtering.
        final dayKey = ReportsService.formatDay(log.loggedAt);
        foodCounts.update(dayKey, (value) => value + 1, ifAbsent: () => 1);
      }

      setState(() {
        _days = days;
        _foodCountsByDay = foodCounts;
        _calorieGoal = (savedGoals['calories'] as num).toInt();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  int _countFor(ApiDayTotals day) =>
      _foodCountsByDay[ReportsService.formatDay(day.day)] ?? 0;

  @override
  Widget build(BuildContext context) {
    final loggedDays = _days.where((day) => _countFor(day) > 0).toList();
    final averageCalories = loggedDays.isEmpty
        ? 0.0
        : loggedDays.fold<double>(
              0.0,
              (sum, day) => sum + day.caloriesKcal,
            ) /
            loggedDays.length;
    final averageProtein = loggedDays.isEmpty
        ? 0.0
        : loggedDays.fold<double>(
              0.0,
              (sum, day) => sum + day.proteinG,
            ) /
            loggedDays.length;
    final withinGoal = loggedDays
        .where((day) => day.caloriesKcal <= _calorieGoal)
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Weekly history'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 36),
                        const SizedBox(height: 12),
                        Text(
                          'Could not load weekly history: $_error',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Last 7 days',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Average ${averageCalories.toStringAsFixed(0)} kcal/day · '
                              '${averageProtein.toStringAsFixed(0)} g protein/day',
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Within calorie goal on $withinGoal of '
                              '${loggedDays.length} logged day(s)',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final day in _days)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${_wd[day.day.weekday - 1]} '
                                      '${day.day.day} '
                                      '${_mo[day.day.month - 1]}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      _countFor(day) == 0
                                          ? 'No entries'
                                          : '${day.caloriesKcal.toStringAsFixed(0)} kcal',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: _calorieGoal <= 0
                                        ? 0.0
                                        : (day.caloriesKcal / _calorieGoal)
                                            .clamp(0.0, 1.0),
                                    minHeight: 8,
                                    backgroundColor: AppColors.cardAltBg,
                                    color: day.caloriesKcal > _calorieGoal
                                        ? AppColors.orange
                                        : AppColors.green,
                                  ),
                                ),
                                if (_countFor(day) > 0) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    '${day.proteinG.toStringAsFixed(0)} g protein · '
                                    '${day.omega3G.toStringAsFixed(2)} g omega-3 · '
                                    '${day.omega6G.toStringAsFixed(2)} g omega-6',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'Progress bars use your current saved calorie goal. '
                          'Past goals may have been different.',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
