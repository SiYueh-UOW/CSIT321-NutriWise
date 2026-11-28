
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../widgets/app_widgets.dart';
import '../../theme.dart';
import '../../models/food.dart';
import '../../models/report_metric.dart';
import '../../auth/auth_state.dart';
import '../../services/reports_service.dart';
import '../../services/nutrition_service.dart';
import '../../services/food_log_service.dart';
import '../../services/goals_service.dart';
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

String _fmtCustomAmount(double value) {
  final text = value.toStringAsFixed(4);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Custom totals are only the sum of known measurements. Coverage matters.
Widget _customNutrientCard(
  List<ApiCustomNutrientTotal> nutrients,
  int foodLogCount,
) => AppCard(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (nutrients.isEmpty)
        const Text(
          'No custom nutrient measurements saved for this period.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        )
      else ...[
        for (var i = 0; i < nutrients.length; i++) ...[
          if (i > 0) const Divider(height: 20, color: AppColors.cardBorder),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nutrients[i].name,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  if (!nutrients[i].isActive)
                    const Text('Inactive nutrient · historical value',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  Text('Recorded in ${nutrients[i].recordedFoodLogs} of '
                      '$foodLogCount food logs',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              )),
              const SizedBox(width: 12),
              Text('${_fmtCustomAmount(nutrients[i].amount)} ${nutrients[i].unit}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ],
      const SizedBox(height: 10),
      const Text(
        'Totals include only foods with known values; missing values are not zero. '
        'These nutrients do not have goal targets yet.',
        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
      ),
    ],
  ),
);

class _CustomRangeSum {
  final int nutrientId;
  String name;
  String unit;
  bool isActive;
  double amount;
  int recordedFoodLogs;
  _CustomRangeSum(ApiCustomNutrientTotal initial)
      : nutrientId = initial.nutrientId,
        name = initial.name,
        unit = initial.unit,
        isActive = initial.isActive,
        amount = 0,
        recordedFoodLogs = 0;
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
  DailyNutritionSummary? _summary;
  List<ApiFoodLog> _logs = [];
  List<ApiCustomNutrientTotal> _customSummary = [];
  int _foodLogCount = 0;
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() { _loading = false; _error = 'Please log in again.'; });
      return;
    }
    final currentRequest = ++_requestId;
    final day = _day;
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait<Object>([
        ReportsService().getDetailedSummaryForDay(accessToken: token, day: day),
        ReportsService().getLogsForDay(accessToken: token, day: day),
      ]);
      if (!mounted || currentRequest != _requestId) return;
      setState(() {
        final detailed = results[0] as ApiDetailedSummary;
        _summary = detailed.summary;
        _customSummary = detailed.customNutrients;
        _foodLogCount = detailed.foodLogCount;
        _logs = results[1] as List<ApiFoodLog>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || currentRequest != _requestId) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _shift(int days) {
    setState(() => _day = _day.add(Duration(days: days)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isToday = _sameDay(_day, DateTime.now());
    final sum = _summary;
    final logs = _logs;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      children: [
        // DATE NAVIGATION — unchanged visual design.
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _shift(-1),
              ),
              Column(
                children: [
                  Text(_dayLabel(_day),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text('${_day.day} ${_mo[_day.month - 1]} ${_day.year}',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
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
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          AppCard(child: Column(children: [
            Text('Could not load report: $_error'),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ]))
        else if (sum != null) ...[
          const Text('DAILY NUTRITION SUMMARY', style: AppTextStyles.label),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NutrientBar(label: 'Calories', value: sum.caloriesKcal,
                    goal: sum.goals.calories.toDouble(), unit: 'kcal'),
                const SizedBox(height: 18),
                NutrientBar(label: 'Protein', value: sum.proteinG,
                    goal: sum.goals.proteinG.toDouble(), unit: 'g'),
                const SizedBox(height: 18),
                NutrientBar(label: 'Water', value: sum.waterMl.toDouble(),
                    goal: sum.goals.waterMl.toDouble(), unit: 'ml'),
                const SizedBox(height: 18),
                if (sum.goals.omega3G != null && sum.goals.omega3G! > 0)
                  NutrientBar(label: 'Omega-3', value: sum.omega3G,
                      goal: sum.goals.omega3G!, unit: 'g')
                else
                  _plainNutrient('Omega-3', sum.omega3G),
                const SizedBox(height: 18),
                if (sum.goals.omega6G != null && sum.goals.omega6G! > 0)
                  NutrientBar(label: 'Omega-6', value: sum.omega6G,
                      goal: sum.goals.omega6G!, unit: 'g')
                else
                  _plainNutrient('Omega-6', sum.omega6G),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('ADDITIONAL NUTRIENTS', style: AppTextStyles.label),
          const SizedBox(height: 10),
          _customNutrientCard(_customSummary, _foodLogCount),
          const SizedBox(height: 18),
          const Text('MEAL BREAKDOWN', style: AppTextStyles.label),
          const SizedBox(height: 10),
          if (logs.isEmpty)
            AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                const Icon(Icons.restaurant_outlined, size: 38, color: AppColors.green),
                const SizedBox(height: 10),
                const Text('No food logged',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                const Text('Nothing was logged on this day.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                if (isToday) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/food-search'),
                    icon: const Icon(Icons.add), label: const Text('Add food'),
                  ),
                ],
              ]),
            )
          else ...[
            AppCard(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Calories by meal',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                for (final meal in Meal.values)
                  if (logs.any((log) => log.mealType == meal.name.toUpperCase()))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        Expanded(child: Text(meal.label,
                            style: const TextStyle(fontSize: 13))),
                        Text(
                          '${logs.where((log) => log.mealType == meal.name.toUpperCase()).fold<double>(0.0, (a, log) => a + log.caloriesKcal).toStringAsFixed(0)} kcal',
                          style: const TextStyle(fontSize: 12,
                              color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                        ),
                      ]),
                    ),
              ],
            )),
            const SizedBox(height: 12),
            AppCard(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Foods logged',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                for (final log in logs)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(children: [
                      Container(
                        width: 34, height: 34,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF1E9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.restaurant, size: 17,
                            color: AppColors.greenDark),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(log.foodName,
                          style: const TextStyle(fontSize: 12))),
                      Text(
                        '${log.quantity.toStringAsFixed(0)} ${log.servingUnit} · ${log.caloriesKcal.toStringAsFixed(0)} kcal',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ]),
                  ),
              ],
            )),
          ],
        ],
      ],
    );
  }

  Widget _plainNutrient(String label, double value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          Text('${value.toStringAsFixed(2)} g',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      );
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
  List<ApiDayTotals> _days = [];
  NutritionGoals? _goals;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() { _loading = false; _error = 'Please log in again.'; });
      return;
    }
    setState(() { _loading = true; _error = null; });
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day);
    final start = end.subtract(Duration(days: widget.days - 1));
    try {
      final results = await Future.wait<Object>([
        ReportsService().getDailyTotals(accessToken: token, start: start, end: end),
        GoalsService().getGoals(token),
      ]);
      if (!mounted) return;
      setState(() {
        _days = results[0] as List<ApiDayTotals>;
        _goals = NutritionGoals.fromJson(results[1] as Map<String, dynamic>);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  double _value(ApiDayTotals d, ReportMetric m) => switch (m) {
    ReportMetric.calories => d.caloriesKcal,
    ReportMetric.protein => d.proteinG,
    ReportMetric.omega3 => d.omega3G,
    ReportMetric.omega6 => d.omega6G,
    ReportMetric.water => d.waterMl.toDouble(),
  };

  double? _goal(ReportMetric m) => switch (m) {
    ReportMetric.calories => _goals?.calories.toDouble(),
    ReportMetric.protein => _goals?.proteinG.toDouble(),
    ReportMetric.omega3 => _goals?.omega3G,
    ReportMetric.omega6 => _goals?.omega6G,
    ReportMetric.water => _goals?.waterMl.toDouble(),
  };

  @override
  Widget build(BuildContext context) {
    final values = _days.map((day) => _value(day, _metric)).toList();
    final active = values.where((value) => value > 0).toList();
    final avg = active.isEmpty ? 0.0
        : active.fold<double>(0.0, (a, value) => a + value) / active.length;
    final best = active.isEmpty ? 0.0
        : active.reduce((a, b) => a > b ? a : b);
    final goal = _goal(_metric);
    final onTarget = goal == null || goal <= 0 ? 0 : active.where((value) =>
      _metric == ReportMetric.calories ? value <= goal : value >= goal,
    ).length;
    final labels = <String>[
      for (var i = 0; i < _days.length; i++)
        widget.days == 7
          ? _wd[_days[i].day.weekday - 1].substring(0, 1)
          : (i % 5 == 0 ? '${_days[i].day.day}' : ''),
    ];

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Could not load reports: $_error'),
          TextButton(onPressed: _load, child: const Text('Retry')),
        ],
      ));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      children: [
        const Text('SELECT NUTRIENT', style: AppTextStyles.label),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: ReportMetric.values.map((metric) => ChoiceChip(
            label: Text(metric.label),
            selected: _metric == metric,
            selectedColor: AppColors.chipBg,
            onSelected: (_) => setState(() => _metric = metric),
          )).toList(),
        ),
        const SizedBox(height: 18),
        AppCard(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${_metric.label} · last ${widget.days} days',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(widget.days == 7
                ? 'Your daily progress over the past week'
                : 'Your daily progress over the past month',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(height: 18),
            SimpleBarChart(
              values: values, labels: labels,
              goal: goal != null && goal > 0 ? goal : null,
              highlightOver: _metric == ReportMetric.calories,
            ),
            if (goal != null && goal > 0)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(children: [
                  Container(width: 8, height: 8,
                      decoration: const BoxDecoration(
                          color: AppColors.orange, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(
                    'Goal: ${_metric.format(goal)} ${_metric.unit}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  )),
                ]),
              ),
          ],
        )),
        const SizedBox(height: 18),
        Text('ADDITIONAL NUTRIENTS · LAST ${widget.days} DAYS',
          style: AppTextStyles.label),
        const SizedBox(height: 10),
        _customRangeCard(_days),
        const SizedBox(height: 18),
        const Text('PERFORMANCE SUMMARY', style: AppTextStyles.label),
        const SizedBox(height: 10),
        AppCard(child: Column(
          children: [
            _stat('Daily average (days with intake)',
                '${_metric.format(avg)} ${_metric.unit}', Icons.trending_up),
            const Divider(height: 18, color: AppColors.cardBorder),
            _stat('Highest day',
                '${_metric.format(best)} ${_metric.unit}', Icons.arrow_upward),
            const Divider(height: 18, color: AppColors.cardBorder),
            _stat('Days with data',
                '${active.length} of ${widget.days}', Icons.calendar_today_outlined),
            if (goal != null && goal > 0) ...[
              const Divider(height: 18, color: AppColors.cardBorder),
              _stat(_metric == ReportMetric.calories
                  ? 'Days within goal' : 'Days goal reached',
                  '$onTarget of ${active.length}', Icons.flag_outlined),
            ],
          ],
        )),
        const SizedBox(height: 6),
        const Text('Weekly/monthly goal lines use your current saved goals.',
            style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
      ],
    );
  }

  Widget _customRangeCard(List<ApiDayTotals> days) {
    final foodLogCount = days.fold<int>(0, (total, day) => total + day.foodLogCount);
    final combined = <int, _CustomRangeSum>{};
    for (final day in days) {
      for (final nutrient in day.customNutrients) {
        final entry = combined.putIfAbsent(
          nutrient.nutrientId, () => _CustomRangeSum(nutrient),
        );
        entry.amount += nutrient.amount;
        entry.recordedFoodLogs += nutrient.recordedFoodLogs;
        entry.name = nutrient.name;
        entry.unit = nutrient.unit;
        entry.isActive = nutrient.isActive;
      }
    }
    final items = combined.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return AppCard(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (items.isEmpty)
          const Text('No custom nutrient measurements saved for this period.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary))
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 20, color: AppColors.cardBorder),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(items[i].name, style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
                  if (!items[i].isActive)
                    const Text('Inactive nutrient · historical values',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  Text('Recorded in ${items[i].recordedFoodLogs} of '
                       '$foodLogCount food logs',
                    style: const TextStyle(fontSize: 11,
                        color: AppColors.textSecondary)),
                ],
              )),
              const SizedBox(width: 12),
              Text('${_fmtCustomAmount(items[i].amount)} ${items[i].unit}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
          ],
        const SizedBox(height: 10),
        const Text('Totals use recorded values only. Unmeasured nutrients '
          'are not assumed to be zero.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ],
    ));
  }

  Widget _stat(String label, String value, IconData icon) => Row(
    children: [
      Icon(icon, size: 18, color: AppColors.green),
      const SizedBox(width: 10),
      Expanded(child: Text(label, style: const TextStyle(
          fontSize: 12, color: AppColors.textSecondary))),
      Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
    ],
  );
}
