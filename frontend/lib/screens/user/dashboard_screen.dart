import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/food_log_service.dart';
import '../../services/nutrition_service.dart';
import '../../services/reports_service.dart';
import '../../services/custom_nutrient_goals_service.dart';
import '../../services/water_service.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/user_bottom_nav.dart';

/// User dashboard. Real nutrition, goals and water data come from FastAPI.
/// Recipe suggestions and meal reminders still use the sample AppState.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DailyNutritionSummary? _summary;
  List<ApiCustomNutrientTotal> _customNutrients = [];
  List<ApiCustomNutrientGoal> _customGoals = [];
  List<ApiFoodLog> _logs = [];
  bool _loading = true;
  bool _waterBusy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDashboard());
  }

  Future<void> _loadDashboard({bool showLoading = true}) async {
    if (!mounted) return;
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in again to load your dashboard.';
      });
      return;
    }

    try {
      // One authenticated summary request provides both fixed nutrients
      // and custom nutrient totals from saved food-log snapshots.
      final detailed = await ReportsService().getDetailedSummaryForDay(
        accessToken: token,
        day: DateTime.now(),
      );
      final summary = detailed.summary;
      final logs = await FoodLogService().getFoodLogs(token);
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _customNutrients = detailed.customNutrients;
        _customGoals = detailed.customNutrientGoals;
        _logs = logs;
        _error = null;
        _loading = false;
      });
      debugPrint('>>> MYSQL DASHBOARD: ${summary.caloriesKcal} kcal, '
          '${summary.proteinG} g protein, ${logs.length} entries <<<');
    } catch (e) {
      debugPrint('>>> DASHBOARD API ERROR: $e <<<');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load the nutrition dashboard. Check FastAPI.';
      });
    }
  }

  Future<void> _addWater(int amountMl) async {
    if (_waterBusy) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;
    setState(() => _waterBusy = true);
    try {
      await WaterService().addWater(accessToken: token, amountMl: amountMl);
      if (mounted) await _loadDashboard(showLoading: false);
    } catch (e) {
      debugPrint('>>> WATER SAVE ERROR: $e <<<');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save water intake.')),
        );
      }
    } finally {
      if (mounted) setState(() => _waterBusy = false);
    }
  }

  Future<void> _resetWater() async {
    if (_waterBusy) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;
    setState(() => _waterBusy = true);
    try {
      await WaterService().resetTodayWater(token);
      if (mounted) await _loadDashboard(showLoading: false);
    } catch (e) {
      debugPrint('>>> WATER RESET ERROR: $e <<<');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not reset water intake.')),
        );
      }
    } finally {
      if (mounted) setState(() => _waterBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final auth = context.watch<AuthState>();
    final summary = _summary;

    final rawName = auth.email?.split('@').first.split('.').first ?? '';
    final firstName = rawName.trim().isEmpty ? 'there' : rawName;
    final today = summary?.day ?? DateTime.now();

    // These two features have not yet been linked to the backend.
    final recommendations = state.recommendations();
    final reminders = state.missedMealReminders();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: _DashboardHeader(firstName: firstName, date: today),
            ),
            Expanded(
              child: _loading && summary == null
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline, size: 40,
                                    color: AppColors.greenDark),
                                const SizedBox(height: 12),
                                Text(_error!, textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: _loadDashboard,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : summary == null
                          ? const Center(child: Text('No nutrition data available.'))
                          : _buildDashboard(
                              context,
                              summary,
                              recommendations,
                              reminders,
                            ),
            ),
            const UserBottomNav(currentIndex: 0),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    DailyNutritionSummary summary,
    List<Recommendation> recommendations,
    List<String> reminders,
  ) {
    final remaining = summary.goals.calories - summary.caloriesKcal;
    final calorieProgress = summary.goals.calories <= 0
        ? 0.0
        : (summary.caloriesKcal / summary.goals.calories)
            .clamp(0.0, 1.0).toDouble();
    final mealCount = _logs.map((log) => log.mealType).toSet().length;

    return RefreshIndicator(
      onRefresh: () => _loadDashboard(showLoading: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        children: [
          _CalorieCard(
            consumed: summary.caloriesKcal,
            goal: summary.goals.calories,
            remaining: remaining,
            progress: calorieProgress,
            isOverGoal: remaining < 0,
          ),
          const SizedBox(height: 12),
          _DailyLogSummary(
            itemCount: _logs.length,
            mealCount: mealCount,
            onTap: () async {
              await Navigator.pushNamed(context, '/diary');
              if (mounted) await _loadDashboard(showLoading: false);
            },
          ),
          const SizedBox(height: 20),
          const _SectionHeading(title: 'NUTRITION PROGRESS'),
          const SizedBox(height: 12),
          _NutritionProgressCard(
            icon: Icons.fitness_center,
            iconColor: AppColors.greenDark,
            title: 'Protein',
            value: summary.proteinG,
            goal: summary.goals.proteinG.toDouble(),
            unit: 'g',
          ),
          const SizedBox(height: 10),
          _OmegaCard(
            title: 'Omega-3',
            subtitle: 'Daily intake',
            total: summary.omega3G,
            sources: summary.omega3Sources,
            icon: Icons.water_drop_outlined,
            tint: const Color(0xFFEAF1E9),
          ),
          const SizedBox(height: 10),
          _OmegaCard(
            title: 'Omega-6',
            subtitle: 'Daily intake',
            total: summary.omega6G,
            sources: summary.omega6Sources,
            icon: Icons.spa_outlined,
            tint: const Color(0xFFF1EEE5),
          ),
          const SizedBox(height: 8),
          const Text(
            'Nutrient totals use available food records; missing omega data '
            'may be reported as zero by the current backend.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 22),
          const _SectionHeading(title: 'ADDITIONAL NUTRIENTS'),
          const SizedBox(height: 10),
          _CustomNutrientsCard(nutrients: _customNutrients, goals: _customGoals),
          const SizedBox(height: 22),
          const _SectionHeading(title: 'QUICK ACTIONS'),
          const SizedBox(height: 10),
          _quickAction(context, '+ Log food', '/food-search', filled: true),
          const SizedBox(height: 10),
          _quickAction(context, 'Explore recipes', '/recipes', filled: false),
          const SizedBox(height: 22),
          const _SectionHeading(title: 'WATER INTAKE'),
          const SizedBox(height: 10),
          _WaterCard(
            consumed: summary.waterMl,
            goal: summary.goals.waterMl,
            onAdd: _addWater,
            onReset: _waterBusy ? null : _resetWater,
          ),
          if (_waterBusy) const Padding(
            padding: EdgeInsets.only(top: 6),
            child: LinearProgressIndicator(),
          ),
          const SizedBox(height: 22),
          const _SectionHeading(title: 'MEAL RECOMMENDATIONS (DEMO)'),
          const SizedBox(height: 6),
          const Text(
            'Suggestions below still use sample data, not your MySQL diary.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 10),
          _RecommendationTile(onTap: () => Navigator.pushNamed(context, '/recipes')),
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
                          fontWeight: FontWeight.w700, fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${recommendation.recipe.kcal.round()} kcal per serving',
                        style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 11,
                        ),
                      ),
                      if (recommendation.reasons.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          recommendation.reasons.first,
                          style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 11,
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
                color: AppColors.textSecondary, fontSize: 12,
              ),
            ),
          ],
          if (reminders.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ReminderBanner(
              message: reminders.first,
              onTap: () => Navigator.pushNamed(context, '/food-search'),
            ),
          ],
        ],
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
      onTap: () async {
        await Navigator.pushNamed(context, route);
        if (mounted) await _loadDashboard(showLoading: false);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: filled ? AppColors.green : Colors.white,
          border: filled ? null : Border.all(color: AppColors.cardBorder),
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
                color: filled ? Colors.white : AppColors.textPrimary,
              ),
            ),
            Icon(
              Icons.arrow_forward,
              size: 16,
              color: filled ? Colors.white : AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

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

/// Phase 2B.5: compare measured custom nutrient snapshots with the user's
/// effective daily goals. No recorded measurement is never displayed as zero.
class _CustomNutrientsCard extends StatelessWidget {
  final List<ApiCustomNutrientTotal> nutrients;
  final List<ApiCustomNutrientGoal> goals;

  const _CustomNutrientsCard({required this.nutrients, required this.goals});

  String _displayAmount(double amount) {
    if (amount == 0) return '0';
    final magnitude = amount.abs();
    final decimals = magnitude >= 1 ? 2 : (magnitude >= 0.01 ? 4 : 6);
    final formatted = amount.toStringAsFixed(decimals);
    final trimmed = formatted.replaceFirst(RegExp(r'\.?0+$'), '');
    if (trimmed == '0' || trimmed == '-0' || trimmed.isEmpty) {
      return amount.toStringAsExponential(2);
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final measured = {for (final nutrient in nutrients) nutrient.nutrientId: nutrient};
    final targets = {
      for (final goal in goals)
        if (goal.targetAmount != null) goal.nutrientId: goal,
    };
    final ids = <int>{...measured.keys, ...targets.keys}.toList()
      ..sort((a, b) {
        final aName = measured[a]?.name ?? targets[a]?.name ?? '';
        final bName = measured[b]?.name ?? targets[b]?.name ?? '';
        return aName.compareTo(bName);
      });

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: ids.isEmpty
          ? const Text(
              'No additional nutrient measurements or targets yet. '
              'Log a food with a custom nutrient or set a target in Goals.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < ids.length; i++) ...[
                  if (i > 0) const Divider(height: 24),
                  _nutrientRow(measured[ids[i]], targets[ids[i]]),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Progress is calculated from recorded amounts only. '
                  'Foods with unknown values may make the intake incomplete.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 10),
                ),
              ],
            ),
    );
  }

  Widget _nutrientRow(ApiCustomNutrientTotal? measured,
      ApiCustomNutrientGoal? goal) {
    final hasMeasurement = measured != null;
    final target = goal?.targetAmount;
    final amount = measured?.amount;
    final partial = measured != null &&
        measured.recordedFoodLogs < measured.totalFoodLogs;
    final fraction = target != null && amount != null
        ? (amount / target).clamp(0.0, 1.0).toDouble()
        : null;
    final percent = target != null && amount != null
        ? (amount / target * 100).round()
        : null;
    final unit = measured?.unit ?? goal!.unit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _IconBadge(
              icon: Icons.science_outlined,
              color: AppColors.greenDark,
              background: Color(0xFFEAF1E9),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    measured?.name ?? goal!.name,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hasMeasurement
                        ? 'Recorded in ${measured.recordedFoodLogs} '
                            'of ${measured.totalFoodLogs} food logs'
                        : 'No intake measurement recorded today',
                    style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 10,
                    ),
                  ),
                  if (partial) ...[
                    const SizedBox(height: 3),
                    const Text(
                      'Partial data - other foods are unknown',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
                    ),
                  ],
                  if (measured != null && !measured.isActive) ...[
                    const SizedBox(height: 3),
                    const Text(
                      'Inactive nutrient (historical value)',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount == null
                      ? 'No data'
                      : '${_displayAmount(amount)} $unit',
                  style: const TextStyle(
                    color: AppColors.greenDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (target != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Goal ${_displayAmount(target)} $unit',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
                  ),
                ],
              ],
            ),
          ],
        ),
        if (target != null) ...[
          const SizedBox(height: 9),
          if (fraction != null) ...[
            LinearProgressIndicator(
              value: fraction,
              minHeight: 6,
              backgroundColor: const Color(0xFFE5EBE4),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.greenDark),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            percent == null
                ? 'Progress unavailable until intake is recorded'
                : '$percent% of your daily target'
                    '${partial ? ' (partial measurements)' : ''}',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
          ),
        ],
      ],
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
