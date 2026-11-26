import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/food.dart';
import '../../auth/auth_state.dart';
import '../../services/food_log_service.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';
import 'log_food_screen.dart';

/// Today's saved food diary, retrieved from the FastAPI/MySQL backend.
class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  List<ApiFoodLog> _logs = [];
  bool _loading = true;
  bool _deleting = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLogs());
  }

  Future<void> _loadLogs() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _loadError = null;
    });

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _loadError = 'Please log in again to view your diary.';
      });
      return;
    }

    try {
      final logs = await FoodLogService().getFoodLogs(token);
      if (!mounted) return;
      setState(() {
        _logs = logs;
        _loading = false;
      });
      debugPrint('>>> FOOD LOGS LOADED FROM MYSQL: ${logs.length} <<<');
    } catch (e) {
      debugPrint('>>> FOOD DIARY API ERROR: $e <<<');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Could not load your saved diary. Check FastAPI.';
      });
    }
  }

  List<ApiFoodLog> _logsForMeal(Meal meal) => _logs
      .where((log) => log.mealType == meal.name.toUpperCase())
      .toList();

  Future<void> _confirmDelete(ApiFoodLog log) async {
    if (_deleting) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete entry?'),
        content: Text(
          'Remove ${log.foodName} '
          '(${log.quantity.toStringAsFixed(0)} ${log.servingUnit}) from today?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.orange),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }

    setState(() => _deleting = true);
    try {
      await FoodLogService().deleteFoodLog(
        accessToken: token,
        logId: log.id,
      );
      if (!mounted) return;
      setState(() => _logs.removeWhere((item) => item.id == log.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food log deleted from MySQL.')),
      );
    } catch (e) {
      debugPrint('>>> FOOD LOG DELETE ERROR: $e <<<');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete the entry. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _editSavedLog(ApiFoodLog log) async {
    if (_deleting || _loading) return;

    // Entries without a linked food cannot have nutrient snapshots
    // recalculated by the current backend PUT endpoint.
    if (log.foodId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This custom food entry cannot be edited yet.'),
        ),
      );
      return;
    }

    final changed = await Navigator.pushNamed<bool>(
      context,
      '/log-food',
      arguments: LogFoodArgs(editingSaved: log),
    );

    if (!mounted) return;
    if (changed == true) {
      await _loadLogs();
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCalories = _logs.fold<double>(
      0,
      (total, log) => total + log.caloriesKcal,
    );

    final mealCount = _logs
        .map((log) => log.mealType)
        .toSet()
        .length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER - SAME STRUCTURE AS DASHBOARD
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'YOUR NUTRITION',
                          style: AppTextStyles.label,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Today's Diary",
                          style: AppTextStyles.heading.copyWith(
                            fontSize: 25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Keep track of what you eat.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Weekly history',
                      icon: const Icon(
                        Icons.bar_chart_outlined,
                        color: AppColors.greenDark,
                      ),
                      onPressed: () {
                        Navigator.pushNamed(context, '/history');
                      },
                    ),
                  ),
                ],
              ),
            ),

            // SCROLLABLE DIARY CONTENT
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _loadError != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_loadError!),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _loadLogs,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      : ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                children: [
                  // DAILY SUMMARY
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF345D46),
                          Color(0xFF527B60),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "TODAY'S INTAKE",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                totalCalories.toStringAsFixed(0),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Text(
                                'kcal consumed',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 55,
                          color: Colors.white30,
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'FOOD ENTRIES',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${_logs.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '$mealCount meals logged',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  // ADD FOOD ACTION
                  InkWell(
                    onTap: () {
                      Navigator.pushNamed(context, '/food-search');
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.green,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.add_circle_outline,
                            color: Colors.white,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Add food to diary',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward,
                            color: Colors.white,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  const _DiarySectionHeading(
                    title: 'MEAL ENTRIES',
                  ),

                  const SizedBox(height: 12),

                  // EMPTY STATE
                  if (_logs.isEmpty)
                    AppCard(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.menu_book_outlined,
                            size: 42,
                            color: AppColors.greenDark,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Nothing logged yet today',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Start recording your meals to track '
                            'your daily nutrition.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () {
                              Navigator.pushNamed(
                                context,
                                '/food-search',
                              );
                            },
                            child: const Text('Find food'),
                          ),
                        ],
                      ),
                    ),

                  // GROUP FOOD BY MEAL
                  for (final meal in Meal.values)
                    if (_logsForMeal(meal).isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(
                          top: 10,
                          bottom: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                meal.label,
                                style: AppTextStyles.heading.copyWith(
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            Text(
                              '${_logsForMeal(meal).fold<double>(
                                0,
                                (total, log) => total + log.caloriesKcal,
                              ).toStringAsFixed(0)} kcal',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.greenDark,
                              ),
                            ),
                          ],
                        ),
                      ),

                      for (final log in _logsForMeal(meal))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            padding: const EdgeInsets.fromLTRB(
                              14,
                              12,
                              4,
                              12,
                            ),
                            onTap: () => _editSavedLog(log),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEAF1E9),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.restaurant_outlined,
                                    color: AppColors.greenDark,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        log.foodName,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${log.quantity.toStringAsFixed(0)} ${log.servingUnit}'
                                        ' · '
                                        '${log.caloriesKcal.toStringAsFixed(0)} kcal',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete entry',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                  onPressed: _deleting
                                      ? null
                                      : () => _confirmDelete(log),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                ],
              ),
            ),

            // FIXED BOTTOM NAVIGATION
            const UserBottomNav(currentIndex: 1),
          ],
        ),
      ),
    );
  }
}

class _DiarySectionHeading extends StatelessWidget {
  final String title;

  const _DiarySectionHeading({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.label.copyWith(
        color: AppColors.textSecondary,
      ),
    );
  }
}
