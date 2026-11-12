import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/app_bottom_nav.dart';

/// Progress Reports. Covers US#39 (progress overview), #67-69 (Day/Week/Month
/// toggle) and #70-74 (nutrient filter: calories/protein/omega-3/omega-6/water).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _range = 1; // 0=Day, 1=Week, 2=Month
  int _nutrient = 0; // 0=Calories,1=Protein,2=Omega-3,3=Omega-6,4=Water
  final _ranges = ['Day', 'Week', 'Month'];
  final _nutrients = ['Calories', 'Protein', 'Omega-3', 'Omega-6', 'Water'];
  final _bars = [0.6, 0.75, 0.5, 0.9, 0.65, 0.8, 0.72];
  final _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Progress', style: TextStyle(fontFamily: 'Fraunces', fontSize: 21, fontWeight: FontWeight.w600)),
                  // US#67-69 — Day / Week / Month toggle
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(10)),
                    child: Row(
                      children: List.generate(_ranges.length, (i) {
                        final selected = i == _range;
                        return InkWell(
                          onTap: () => setState(() => _range = i),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: selected ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(_ranges[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? AppColors.textPrimary : AppColors.textMuted)),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  // US#70-74 — nutrient filter chips
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _nutrients.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final selected = i == _nutrient;
                        return ChoiceChip(
                          label: Text(_nutrients[i]),
                          selected: selected,
                          onSelected: (_) => setState(() => _nutrient = i),
                          selectedColor: AppColors.green,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.textSecondary),
                          side: BorderSide(color: selected ? AppColors.green : AppColors.cardBorder),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${_nutrients[_nutrient]} · last 7 days', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 120,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(_bars.length, (i) {
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 90 * _bars[i],
                                    decoration: BoxDecoration(
                                      color: i == 6 ? AppColors.orange : AppColors.green,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(_days[i], style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                ],
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('WEEKLY AVERAGES', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.7,
                    children: const [
                      _AvgTile(label: 'PROTEIN', value: '82g / day'),
                      _AvgTile(label: 'WATER', value: '1.8L / day'),
                      _AvgTile(label: 'OMEGA-3', value: '1.1g / day'),
                      _AvgTile(label: 'OMEGA-6', value: '9.4g / day'),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text('STREAKS & GOALS', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _streakRow(Icons.local_fire_department, 'Logging streak', '7 days in a row'),
                  const SizedBox(height: 10),
                  _streakRow(Icons.water_drop_outlined, 'Hydration goal', 'Hit 5 of 7 days this week'),
                ],
              ),
            ),
            const AppBottomNav(currentIndex: 3),
          ],
        ),
      ),
    );
  }

  Widget _streakRow(IconData icon, String title, String detail) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: AppColors.orange),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AvgTile extends StatelessWidget {
  final String label;
  final String value;
  const _AvgTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: AppTextStyles.label),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
