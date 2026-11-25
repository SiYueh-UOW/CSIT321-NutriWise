import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';

/// US#39 weekly nutrition history (last 7 days, today first).
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final days = s.lastDays(7);
    final logged = days.where((d) => d.items > 0).toList();
    final avgKcal = logged.isEmpty ? 0.0 : logged.fold(0.0, (a, d) => a + d.kcal) / logged.length;
    final avgProtein = logged.isEmpty ? 0.0 : logged.fold(0.0, (a, d) => a + d.protein) / logged.length;
    final inGoal = logged.where((d) => d.kcal <= s.goals.calories).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Weekly history'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Last 7 days', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text('Average ${avgKcal.toStringAsFixed(0)} kcal/day · ${avgProtein.toStringAsFixed(0)} g protein/day',
                    style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 4),
                Text('Within calorie goal on $inGoal of ${logged.length} logged day(s)',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final d in days)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${_wd[d.day.weekday - 1]} ${d.day.day} ${_mo[d.day.month - 1]}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        Text(d.items == 0 ? 'No entries' : '${d.kcal.toStringAsFixed(0)} kcal',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: s.goals.calories == 0 ? 0 : (d.kcal / s.goals.calories).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: AppColors.cardAltBg,
                        color: d.kcal > s.goals.calories ? AppColors.orange : AppColors.green,
                      ),
                    ),
                    if (d.items > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                          '${d.protein.toStringAsFixed(0)} g protein · ${d.omega3.toStringAsFixed(1)} g omega-3 · ${d.omega6.toStringAsFixed(1)} g omega-6',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
