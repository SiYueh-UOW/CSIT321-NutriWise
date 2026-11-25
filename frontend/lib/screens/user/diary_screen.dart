
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/food.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';
import 'log_food_screen.dart';

/// Today's food diary grouped by meal.
/// Tap an entry to edit; delete button removes an entry.
class DiaryScreen extends StatelessWidget {
  const DiaryScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, FoodLog log) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete entry?'),
        content: Text(
          'Remove ${log.food.name} '
          '(${log.grams.toStringAsFixed(0)} g) from today?',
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

    if (ok == true && context.mounted) {
      context.read<AppState>().deleteLog(log.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final totalCalories = state.todayLogs.fold<double>(
      0,
      (total, log) => total + log.kcal,
    );

    final mealCount = state.todayLogs
        .map((log) => log.meal)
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
              child: ListView(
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
                                '${state.todayLogs.length}',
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
                  if (state.todayLogs.isEmpty)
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
                    if (state.logsForMeal(meal).isNotEmpty) ...[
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
                              '${state.logsForMeal(meal).fold<double>(
                                0,
                                (total, log) => total + log.kcal,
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

                      for (final log in state.logsForMeal(meal))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            padding: const EdgeInsets.fromLTRB(
                              14,
                              12,
                              4,
                              12,
                            ),
                            onTap: () {
                              Navigator.pushNamed(
                                context,
                                '/log-food',
                                arguments: LogFoodArgs(editing: log),
                              );
                            },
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
                                        log.food.name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${log.grams.toStringAsFixed(0)} g'
                                        ' · '
                                        '${log.kcal.toStringAsFixed(0)} kcal',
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
                                  onPressed: () {
                                    _confirmDelete(context, log);
                                  },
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
