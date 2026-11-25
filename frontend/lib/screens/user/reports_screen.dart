
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../widgets/app_widgets.dart';
import '../../theme.dart';
import '../../models/food.dart';
import '../../models/report_metric.dart';
import '../../state/app_state.dart';
import '../../widgets/bar_chart.dart';
import '../../widgets/user_bottom_nav.dart';

const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mo = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  if (_sameDay(d, now)) return 'Today';
  if (_sameDay(d, now.subtract(const Duration(days: 1)))) {
    return 'Yesterday';
  }
  return '${_wd[d.weekday - 1]} ${d.day} ${_mo[d.month - 1]}';
}

/// US#67 daily, #68 weekly, #69 monthly reports.
/// US#70-74 calories, protein, omega-3, omega-6 and water.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              // HEADER
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'YOUR PROGRESS',
                      style: AppTextStyles.label,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reports',
                      style: AppTextStyles.heading.copyWith(
                        fontSize: 25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Track your nutrition and monitor your goals.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // REPORT PERIOD TABS
              Container(
                margin: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: const TabBar(
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.chipBg,
                    borderRadius: BorderRadius.all(
                      Radius.circular(10),
                    ),
                  ),
                  labelColor: AppColors.greenDark,
                  unselectedLabelColor: AppColors.textMuted,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  tabs: [
                    Tab(text: 'Daily'),
                    Tab(text: 'Weekly'),
                    Tab(text: 'Monthly'),
                  ],
                ),
              ),

              // REPORT CONTENT
              const Expanded(
                child: TabBarView(
                  children: [
                    _DailyTab(),
                    _RangeTab(days: 7),
                    _RangeTab(days: 30),
                  ],
                ),
              ),

              // FIXED BOTTOM NAVIGATION
              const UserBottomNav(currentIndex: 4),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Daily

class _DailyTab extends StatefulWidget {
  const _DailyTab();

  @override
  State<_DailyTab> createState() => _DailyTabState();
}

class _DailyTabState extends State<_DailyTab> {
  DateTime _day = DateTime.now();

  void _shift(int days) {
    setState(() {
      _day = _day.add(Duration(days: days));
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final sum = state.summaryFor(_day);
    final logs = state.logsOn(_day);
    final isToday = _sameDay(_day, DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      children: [
        // DATE NAVIGATION
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 4,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shift(-1),
              ),
              Column(
                children: [
                  Text(
                    _dayLabel(_day),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${_day.day} ${_mo[_day.month - 1]} ${_day.year}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: isToday ? null : () => _shift(1),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        const Text(
          'DAILY NUTRITION SUMMARY',
          style: AppTextStyles.label,
        ),

        const SizedBox(height: 10),

        // NUTRIENT SUMMARY
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NutrientBar(
                label: 'Calories',
                value: sum.kcal,
                goal: state.goals.calories.toDouble(),
                unit: 'kcal',
              ),
              const SizedBox(height: 18),
              NutrientBar(
                label: 'Protein',
                value: sum.protein,
                goal: state.goals.proteinG.toDouble(),
                unit: 'g',
              ),
              const SizedBox(height: 18),
              NutrientBar(
                label: 'Water',
                value: sum.waterMl.toDouble(),
                goal: state.goals.waterMl.toDouble(),
                unit: 'ml',
              ),
              const SizedBox(height: 18),
              NutrientBar(
                label: 'Omega-3',
                value: sum.omega3,
                goal: AppState.omega3TargetG,
                unit: 'g',
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Omega-6',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${sum.omega6.toStringAsFixed(1)} g',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // MEAL BREAKDOWN
        const Text(
          'MEAL BREAKDOWN',
          style: AppTextStyles.label,
        ),

        const SizedBox(height: 10),

        if (logs.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.restaurant_outlined,
                  size: 38,
                  color: AppColors.green,
                ),
                const SizedBox(height: 10),
                const Text(
                  'No food logged',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Nothing was logged on this day.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (isToday) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, '/food-search');
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Add food'),
                  ),
                ],
              ],
            ),
          )
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Calories by meal',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                for (final meal in Meal.values)
                  if (logs.any((log) => log.meal == meal))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              meal.label,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          Text(
                            '${logs.where((log) => log.meal == meal).fold(0.0, (a, log) => a + log.kcal).toStringAsFixed(0)} kcal',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Foods logged',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                for (final log in logs)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF1E9),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.restaurant,
                            size: 17,
                            color: AppColors.greenDark,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            log.food.name,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        Text(
                          '${log.grams.toStringAsFixed(0)} g · ${log.kcal.toStringAsFixed(0)} kcal',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------- Weekly / Monthly

class _RangeTab extends StatefulWidget {
  final int days;

  const _RangeTab({required this.days});

  @override
  State<_RangeTab> createState() => _RangeTabState();
}

class _RangeTabState extends State<_RangeTab> {
  ReportMetric _metric = ReportMetric.calories;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final list = state.lastDays(widget.days).reversed.toList();
    final values = list.map((day) {
      return state.valueFor(day, _metric);
    }).toList();

    final active = values.where((value) => value > 0).toList();

    final avg = active.isEmpty
        ? 0.0
        : active.fold(0.0, (a, value) => a + value) / active.length;

    final best = active.isEmpty
        ? 0.0
        : active.reduce((a, b) => a > b ? a : b);

    final goal = state.goalFor(_metric);

    final onTarget = active.where((value) {
      return state.metGoal(_metric, value);
    }).length;

    final labels = <String>[
      for (var i = 0; i < list.length; i++)
        widget.days == 7
            ? _wd[list[i].day.weekday - 1].substring(0, 1)
            : (i % 5 == 0 ? '${list[i].day.day}' : ''),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      children: [
        const Text(
          'SELECT NUTRIENT',
          style: AppTextStyles.label,
        ),

        const SizedBox(height: 10),

        // METRIC FILTERS
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ReportMetric.values.map((metric) {
            return ChoiceChip(
              label: Text(metric.label),
              selected: _metric == metric,
              selectedColor: AppColors.chipBg,
              onSelected: (_) {
                setState(() => _metric = metric);
              },
            );
          }).toList(),
        ),

        const SizedBox(height: 18),

        // CHART
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_metric.label} · last ${widget.days} days',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.days == 7
                    ? 'Your daily progress over the past week'
                    : 'Your daily progress over the past month',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              SimpleBarChart(
                values: values,
                labels: labels,
                goal: goal,
                highlightOver: _metric == ReportMetric.calories,
              ),
              if (goal != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Goal: ${_metric.format(goal)} ${_metric.unit}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        const Text(
          'PERFORMANCE SUMMARY',
          style: AppTextStyles.label,
        ),

        const SizedBox(height: 10),

        // STATISTICS
        AppCard(
          child: Column(
            children: [
              _stat(
                'Daily average',
                '${_metric.format(avg)} ${_metric.unit}',
                Icons.trending_up,
              ),
              const Divider(height: 18, color: AppColors.cardBorder),
              _stat(
                'Highest day',
                '${_metric.format(best)} ${_metric.unit}',
                Icons.arrow_upward,
              ),
              const Divider(height: 18, color: AppColors.cardBorder),
              _stat(
                'Days with data',
                '${active.length} of ${widget.days}',
                Icons.calendar_today_outlined,
              ),
              if (goal != null) ...[
                const Divider(height: 18, color: AppColors.cardBorder),
                _stat(
                  _metric == ReportMetric.calories
                      ? 'Days within goal'
                      : 'Days goal reached',
                  '$onTarget of ${active.length}',
                  Icons.flag_outlined,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: AppColors.green,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
