import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../widgets/app_widgets.dart';
import '../../theme.dart';
import '../../models/food.dart';
import '../../state/app_state.dart';
import '../../widgets/user_bottom_nav.dart';

/// NutriWise user dashboard.
/// Keeps the existing AppState calculations and navigation so the visual
/// redesign does not change food logging, goals, hydration or nutrient logic.





class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final isOverGoal = state.remainingKcal < 0;

    final calorieProgress = state.goals.calories <= 0
        ? 0.0
        : (state.totalKcal / state.goals.calories)
            .clamp(0.0, 1.0)
            .toDouble();

    final firstName = state.profile.name.trim().isEmpty
        ? 'there'
        : state.profile.name.trim().split(' ').first;

    final today = DateTime.now();
    final recommendations = state.recommendations();
    final reminders = state.missedMealReminders();

    final mealCount =
        state.todayLogs.map((log) => log.meal).toSet().length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: _DashboardHeader(
                firstName: firstName,
                date: today,
              ),
            ),

            // SCROLLABLE DASHBOARD
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                children: [
                  _CalorieCard(
                    consumed: state.totalKcal,
                    goal: state.goals.calories,
                    remaining: state.remainingKcal,
                    progress: calorieProgress,
                    isOverGoal: isOverGoal,
                  ),

                  const SizedBox(height: 12),

                  _DailyLogSummary(
                    itemCount: state.todayLogs.length,
                    mealCount: mealCount,
                    onTap: () {
                      Navigator.pushNamed(context, '/diary');
                    },
                  ),

                  const SizedBox(height: 20),

                  const _SectionHeading(title: 'NUTRITION PROGRESS'),

                  const SizedBox(height: 12),

                  _NutritionProgressCard(
                    icon: Icons.fitness_center,
                    iconColor: AppColors.greenDark,
                    title: 'Protein',
                    value: state.totalProtein,
                    goal: state.goals.proteinG.toDouble(),
                    unit: 'g',
                  ),

                  const SizedBox(height: 10),

                  _OmegaCard(
                    title: 'Omega-3',
                    subtitle: 'Daily intake',
                    total: state.totalOmega3,
                    sources: state.topContributors((log) => log.omega3),
                    icon: Icons.water_drop_outlined,
                    tint: const Color(0xFFEAF1E9),
                  ),

                  const SizedBox(height: 10),

                  _OmegaCard(
                    title: 'Omega-6',
                    subtitle: 'Daily intake',
                    total: state.totalOmega6,
                    sources: state.topContributors((log) => log.omega6),
                    icon: Icons.spa_outlined,
                    tint: const Color(0xFFF1EEE5),
                  ),

                  const SizedBox(height: 22),

                  const _SectionHeading(title: 'QUICK ACTIONS'),

                  const SizedBox(height: 10),

                  _quickAction(
                    context,
                    '+ Log food',
                    '/food-search',
                    filled: true,
                  ),

                  const SizedBox(height: 10),

                  _quickAction(
                    context,
                    'Explore recipes',
                    '/recipes',
                    filled: false,
                  ),

                  const SizedBox(height: 22),

                  const _SectionHeading(title: 'WATER INTAKE'),

                  const SizedBox(height: 10),

                  _WaterCard(
                    consumed: state.waterMl,
                    goal: state.goals.waterMl,
                    onAdd: state.addWater,
                    onReset: state.resetWater,
                  ),

                  const SizedBox(height: 22),

                  const _SectionHeading(title: 'MEAL RECOMMENDATIONS'),

                  const SizedBox(height: 10),

                  _RecommendationTile(
                    onTap: () {
                      Navigator.pushNamed(context, '/recipes');
                    },
                  ),

                  if (recommendations.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ...recommendations.take(2).map(
                      (recommendation) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                recommendation.recipe.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${recommendation.recipe.kcal.round()} kcal per serving',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              if (recommendation.reasons.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  recommendation.reasons.first,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    const Text(
                      'No suitable meal recommendations right now. '
                      'Try logging more food or reviewing your daily goal.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],

                  if (reminders.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _ReminderBanner(
                      message: reminders.first,
                      onTap: () {
                        Navigator.pushNamed(context, '/food-search');
                      },
                    ),
                  ],
                ],
              ),
            ),

            // BOTTOM NAVIGATION - SAME STRUCTURE AS ADMIN
            const UserBottomNav(currentIndex: 0),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(
    BuildContext context,
    String label,
    String route, {
    required bool filled,
  }) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: filled ? AppColors.green : Colors.white,
          border: filled
              ? null
              : Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: filled
                    ? Colors.white
                    : AppColors.textPrimary,
              ),
            ),
            Icon(
              Icons.arrow_forward,
              size: 16,
              color: filled
                  ? Colors.white
                  : AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}




// class DashboardScreen extends StatelessWidget {
//   const DashboardScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     debugPrint('>>> NEW DASHBOARD FILE IS RUNNING <<<');
//     final state = context.watch<AppState>();

//     final isOverGoal = state.remainingKcal < 0;

//     final calorieProgress = state.goals.calories <= 0
//         ? 0.0
//         : (state.totalKcal / state.goals.calories)
//             .clamp(0.0, 1.0)
//             .toDouble();

//     final firstName = state.profile.name.trim().isEmpty
//         ? 'there'
//         : state.profile.name.trim().split(' ').first;

//     final today = DateTime.now();

//     final recommendations = state.recommendations();
//     final reminders = state.missedMealReminders();

//     final mealCount =
//         state.todayLogs.map((log) => log.meal).toSet().length;

//     return Scaffold(
//       backgroundColor: Colors.red,
//       body: SafeArea(
//         child: Column(
//           children: [
//             // HEADER
//             Padding(
//               padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
//               child: _DashboardHeader(
//                 firstName: firstName,
//                 date: today,
//               ),
//             ),

//             // SCROLLABLE DASHBOARD CONTENT
//             Expanded(
//               child: ListView(
//                 padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
//                 children: [
//                   // DAILY CALORIES
//                   _CalorieCard(
//                     consumed: state.totalKcal,
//                     goal: state.goals.calories,
//                     remaining: state.remainingKcal,
//                     progress: calorieProgress,
//                     isOverGoal: isOverGoal,
//                   ),

//                   const SizedBox(height: 22),

//                   // DAILY LOG SUMMARY
//                   _DailyLogSummary(
//                     itemCount: state.todayLogs.length,
//                     mealCount: mealCount,
//                     onTap: () {
//                       Navigator.pushNamed(context, '/diary');
//                     },
//                   ),

//                   const SizedBox(height: 20),

//                   // NUTRITION PROGRESS
//                   const _SectionHeading(
//                     title: 'NUTRITION PROGRESS',
//                   ),

//                   const SizedBox(height: 12),

//                   _NutritionProgressCard(
//                     icon: Icons.fitness_center,
//                     iconColor: AppColors.greenDark,
//                     title: 'Protein',
//                     value: state.totalProtein,
//                     goal: state.goals.proteinG.toDouble(),
//                     unit: 'g',
//                   ),

//                   const SizedBox(height: 10),

//                   // OMEGA-3
//                   _OmegaCard(
//                     title: 'Omega-3',
//                     subtitle: 'Daily intake',
//                     total: state.totalOmega3,
//                     sources: state.topContributors(
//                       (log) => log.omega3,
//                     ),
//                     icon: Icons.water_drop_outlined,
//                     tint: const Color(0xFFEAF1E9),
//                   ),

//                   const SizedBox(height: 10),

//                   // OMEGA-6
//                   _OmegaCard(
//                     title: 'Omega-6',
//                     subtitle: 'Daily intake',
//                     total: state.totalOmega6,
//                     sources: state.topContributors(
//                       (log) => log.omega6,
//                     ),
//                     icon: Icons.spa_outlined,
//                     tint: const Color(0xFFF1EEE5),
//                   ),

//                   const SizedBox(height: 22),

//                   // QUICK ACTIONS
//                   const _SectionHeading(
//                     title: 'QUICK ACTIONS',
//                   ),

//                   const SizedBox(height: 10),

//                   _quickAction(
//                     context,
//                     '+ Log food',
//                     '/food-search',
//                     filled: true,
//                   ),

//                   const SizedBox(height: 10),

//                   _quickAction(
//                     context,
//                     'Explore recipes',
//                     '/recipes',
//                     filled: false,
//                   ),

//                   const SizedBox(height: 22),

//                   // WATER INTAKE
//                   const _SectionHeading(
//                     title: 'WATER INTAKE',
//                   ),

//                   const SizedBox(height: 10),

//                   _WaterCard(
//                     consumed: state.waterMl,
//                     goal: state.goals.waterMl,
//                     onAdd: state.addWater,
//                     onReset: state.resetWater,
//                   ),

//                   const SizedBox(height: 22),

//                   // MEAL RECOMMENDATIONS
//                   const _SectionHeading(
//                     title: 'MEAL RECOMMENDATIONS',
//                   ),

//                   const SizedBox(height: 10),

//                   _RecommendationTile(
//                     onTap: () {
//                       Navigator.pushNamed(context, '/recipes');
//                     },
//                   ),

//                   if (recommendations.isNotEmpty) ...[
//                     const SizedBox(height: 12),
//                     ...recommendations.take(2).map(
//                       (recommendation) => Padding(
//                         padding: const EdgeInsets.only(bottom: 10),
//                         child: AppCard(
//                           padding: const EdgeInsets.all(14),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text(
//                                 recommendation.recipe.name,
//                                 style: const TextStyle(
//                                   fontWeight: FontWeight.w700,
//                                   fontSize: 14,
//                                 ),
//                               ),
//                               const SizedBox(height: 4),
//                               Text(
//                                 '${recommendation.recipe.kcal.round()} kcal per serving',
//                                 style: const TextStyle(
//                                   color: AppColors.textSecondary,
//                                   fontSize: 11,
//                                 ),
//                               ),
//                               if (recommendation.reasons.isNotEmpty) ...[
//                                 const SizedBox(height: 8),
//                                 Text(
//                                   recommendation.reasons.first,
//                                   style: const TextStyle(
//                                     color: AppColors.textSecondary,
//                                     fontSize: 11,
//                                   ),
//                                 ),
//                               ],
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   ] else ...[
//                     const SizedBox(height: 10),
//                     const Text(
//                       'No suitable meal recommendations right now. '
//                       'Try logging more food or reviewing your daily goal.',
//                       style: TextStyle(
//                         color: AppColors.textSecondary,
//                         fontSize: 12,
//                       ),
//                     ),
//                   ],

//                   // MEAL REMINDERS
//                   if (reminders.isNotEmpty) ...[
//                     const SizedBox(height: 12),
//                     _ReminderBanner(
//                       message: reminders.first,
//                       onTap: () {
//                         Navigator.pushNamed(context, '/food-search');
//                       },
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),

//       // FIXED BOTTOM NAVIGATION
//       bottomNavigationBar: const UserBottomNav(
//         currentIndex: 0,
//       ),
//     );
//   }

//   Widget _quickAction(
//     BuildContext context,
//     String label,
//     String route, {
//     required bool filled,
//   }) {
//     return InkWell(
//       onTap: () => Navigator.pushNamed(context, route),
//       borderRadius: BorderRadius.circular(12),
//       child: Container(
//         padding: const EdgeInsets.symmetric(
//           horizontal: 16,
//           vertical: 14,
//         ),
//         decoration: BoxDecoration(
//           color: filled ? AppColors.green : Colors.white,
//           border: filled
//               ? null
//               : Border.all(color: AppColors.cardBorder),
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             Text(
//               label,
//               style: TextStyle(
//                 fontSize: 13,
//                 fontWeight: FontWeight.w600,
//                 color: filled
//                     ? Colors.white
//                     : AppColors.textPrimary,
//               ),
//             ),
//             Icon(
//               Icons.arrow_forward,
//               size: 16,
//               color: filled
//                   ? Colors.white
//                   : AppColors.textPrimary,
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }


class _DashboardHeader extends StatelessWidget {
  final String firstName;
  final DateTime date;

  const _DashboardHeader({required this.firstName, required this.date});

  @override
  Widget build(BuildContext context) {
    debugPrint('>>> DASHBOARD SCREEN IS LOADING <<<');
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Hello, $firstName',
                style: AppTextStyles.heading.copyWith(fontSize: 27),
              ),
              const SizedBox(height: 3),
              const Text(
                'A little progress adds up.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
        Material(
          color: Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.pushNamed(context, '/profile'),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.greenDark,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SectionHeading({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.heading.copyWith(fontSize: 18),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _CalorieCard extends StatelessWidget {
  final double consumed;
  final int goal;
  final double remaining;
  final double progress;
  final bool isOverGoal;

  const _CalorieCard({
    required this.consumed,
    required this.goal,
    required this.remaining,
    required this.progress,
    required this.isOverGoal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF345D46), Color(0xFF527B60)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Daily calorie intake',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'TODAY',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.black.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isOverGoal
                              ? const Color(0xFFFFB184)
                              : const Color(0xFFD9E8D6),
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          consumed.toStringAsFixed(0),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                        const Text(
                          'kcal eaten',
                          style: TextStyle(color: Colors.white70, fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DAILY GOAL',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$goal kcal',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Text(
                      isOverGoal
                          ? '${remaining.abs().toStringAsFixed(0)} kcal over'
                          : '${remaining.toStringAsFixed(0)} kcal left',
                      style: TextStyle(
                        color: isOverGoal
                            ? const Color(0xFFFFD0B6)
                            : const Color(0xFFE2F0DE),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isOverGoal
                          ? 'You have passed your target'
                          : 'Keep going at your own pace',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NutritionProgressCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final double value;
  final double goal;
  final String unit;

  const _NutritionProgressCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.goal,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final progress = goal <= 0
        ? 0.0
        : (value / goal).clamp(0.0, 1.0).toDouble();
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _IconBadge(
            icon: icon,
            color: iconColor,
            background: const Color(0xFFEAF1E9),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${value.toStringAsFixed(1)} / ${goal.toStringAsFixed(0)} $unit',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: AppColors.cardAltBg,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WaterCard extends StatelessWidget {
  final int consumed;
  final int goal;
  final ValueChanged<int> onAdd;
  final VoidCallback? onReset;

  const _WaterCard({
    required this.consumed,
    required this.goal,
    required this.onAdd,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final progress = goal <= 0
        ? 0.0
        : (consumed / goal).clamp(0.0, 1.0).toDouble();
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBadge(
                icon: Icons.water_drop_outlined,
                color: Color(0xFF5D91A5),
                background: Color(0xFFE8F1F4),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Water intake',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '$consumed / $goal ml',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.cardAltBg,
              color: const Color(0xFF6D9EAF),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              _WaterAddButton(label: '+250 ml', onTap: () => onAdd(250)),
              const SizedBox(width: 8),
              _WaterAddButton(label: '+500 ml', onTap: () => onAdd(500)),
              const Spacer(),
              TextButton(
                onPressed: onReset,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Reset'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaterAddButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _WaterAddButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.greenDark,
        side: const BorderSide(color: AppColors.cardBorder),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _OmegaCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double total;
  final List<MapEntry<String, double>> sources;
  final IconData icon;
  final Color tint;

  const _OmegaCard({
    required this.title,
    required this.subtitle,
    required this.total,
    required this.sources,
    required this.icon,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconBadge(
                icon: icon,
                color: AppColors.greenDark,
                background: tint,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${total.toStringAsFixed(2)} g',
                style: const TextStyle(
                  color: AppColors.greenDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 13),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: sources
                  .map(
                    (source) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${source.key} · ${source.value.toStringAsFixed(2)} g',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ] else ...[
            const SizedBox(height: 10),
            const Text(
              'No sources logged yet',
              style: TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecommendationTile extends StatelessWidget {
  final VoidCallback onTap;
  const _RecommendationTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEAF0E8),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.greenDark,
                ),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Meal ideas for you',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Explore meals that fit your nutrition goals',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: AppColors.greenDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyLogSummary extends StatelessWidget {
  final int itemCount;
  final int mealCount;
  final VoidCallback onTap;
  const _DailyLogSummary({
    required this.itemCount,
    required this.mealCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 15,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 7),
            Text(
              '$itemCount item(s) logged across $mealCount meal(s) today',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderBanner extends StatelessWidget {
  final String message;
  final VoidCallback onTap;
  const _ReminderBanner({required this.message, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF1E7),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                color: AppColors.orange,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.orange),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  const _IconBadge({
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color, size: 19),
    );
  }
}
