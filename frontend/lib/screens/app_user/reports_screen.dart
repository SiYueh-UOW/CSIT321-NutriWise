import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/app_bottom_nav.dart';

/// Reports tab — US#39, #67-74.
/// US#39: view weekly nutrition history, to identify eating patterns.
/// US#67/68/69: view daily/weekly/monthly nutrition report (Day/Week/Month toggle).
/// US#70-74: view calorie/protein/omega-3/omega-6/water intake over time
///           (the metric chips above the chart).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _period = 1; // 0 = Day, 1 = Week (default — US#39), 2 = Month
  int _metric = 0; // 0 Calories, 1 Protein, 2 Omega-3, 3 Omega-6, 4 Water

  final _periods = ['Day', 'Week', 'Month'];
  final _metrics = ['Calories', 'Protein', 'Omega-3', 'Omega-6', 'Water'];

  // Mon..Sun bar heights as a fraction of the chart's max height, per metric.
  // TODO: replace with real aggregated intake data from the backend.
  final _chartData = const [0.58, 0.72, 0.64, 0.85, 0.49, 0.91, 0.73];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Progress', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  // US#67/68/69 — Day / Week / Month report toggle.
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(999)),
                    child: Row(
                      children: List.generate(_periods.length, (i) {
                        final selected = i == _period;
                        return GestureDetector(
                          onTap: () => setState(() => _period = i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: selected ? AppColors.green : Colors.transparent, borderRadius: BorderRadius.circular(999)),
                            child: Text(_periods[i], style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600,
                              color: selected ? Colors.white : AppColors.textSecondary,
                            )),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
            // US#70-74 — metric selector (calorie/protein/omega-3/omega-6/water over time).
            SizedBox(
              height: 34,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                scrollDirection: Axis.horizontal,
                itemCount: _metrics.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final selected = i == _metric;
                  return GestureDetector(
                    onTap: () => setState(() => _metric = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.green : Colors.white,
                        border: selected ? null : Border.all(color: AppColors.cardBorder),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(_metrics[i], style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textSecondary,
                      )),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${_metrics[_metric]} · last 7 days', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 110,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: List.generate(7, (i) {
                              const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                              final isToday = i == 6;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.bottomCenter,
                                          child: FractionallySizedBox(
                                            heightFactor: _chartData[i],
                                            widthFactor: 1,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: isToday ? AppColors.green : const Color(0xFFDCE6DF),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(days[i], style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: isToday ? FontWeight.w600 : FontWeight.normal,
                                        color: isToday ? AppColors.textPrimary : AppColors.textMuted,
                                      )),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Avg 1,780 kcal/day', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            Text('Target 2,000', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text('WEEKLY AVERAGES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.3)),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.7,
                    children: const [
                      _StatTile(label: 'PROTEIN', value: '74g', delta: '↑ 6%', deltaColor: AppColors.green),
                      _StatTile(label: 'WATER', value: '1.6L', delta: '↓ 3%', deltaColor: AppColors.orange),
                      _StatTile(label: 'OMEGA-3', value: '1.0g', delta: '↑ 12%', deltaColor: AppColors.green),
                      _StatTile(label: 'OMEGA-6', value: '9.4g', delta: '— 0%', deltaColor: AppColors.textSecondary),
                    ],
                  ),
                  const SizedBox(height: 20),

                  const Text('STREAKS & GOALS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.3)),
                  const SizedBox(height: 12),
                  _streakTile(Icons.favorite_border, const Color(0xFFE7F0EA), AppColors.green, '7-day logging streak', 'Logged every day this week'),
                  const SizedBox(height: 10),
                  _streakTile(Icons.auto_awesome, const Color(0xFFFBEADF), AppColors.orange, 'Protein goal met 5/7 days', 'Closest yet to your weekly target'),
                ],
                    ),
                  ),
                  const AppBottomNav(currentIndex: 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _streakTile(IconData icon, Color bg, Color fg, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: fg, size: 18)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label, value, delta;
  final Color deltaColor;
  const _StatTile({required this.label, required this.value, required this.delta, required this.deltaColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              Text(delta, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: deltaColor)),
            ],
          ),
        ],
      ),
    );
  }
}
