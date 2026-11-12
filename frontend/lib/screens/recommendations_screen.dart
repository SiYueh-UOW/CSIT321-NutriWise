import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/app_bottom_nav.dart';

/// Meal Recommendations ("For you"). Covers US#52-59: filters, allergen
/// exclusion, recipe recommendations tied to remaining macros, and
/// goal-based suggestions.
class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  int _filter = 0;
  final _filters = ['All', 'Within remaining calories', 'Boost protein', 'Boost omega-3'];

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
                children: [
                  InkWell(
                    onTap: () => Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (r) => false),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.arrow_back_ios_new, size: 15),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text('For you', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                children: [
                  // US#55 omega-3 goal banner
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34, height: 34,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
                          child: const Icon(Icons.auto_awesome, size: 17, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("You're at 56% of your omega-3 goal", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                              SizedBox(height: 2),
                              Text('These meals are rich in omega-3 to help close the gap today.', style: TextStyle(fontSize: 12, color: Colors.white70)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // US#53/54 — filter options
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filters.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final selected = i == _filter;
                        return ChoiceChip(
                          label: Text(_filters[i]),
                          selected: selected,
                          onSelected: (_) => setState(() => _filter = i),
                          selectedColor: AppColors.green,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.textSecondary),
                          side: BorderSide(color: selected ? AppColors.green : AppColors.cardBorder),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  // US#56 — allergen exclusion note
                  const Text(
                    'Filtered to exclude your allergens (peanuts, shellfish) — manage these in Nutrition goals.',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 18),
                  const Text('RECOMMENDED FOR DINNER', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _recipeCard(
                    context,
                    title: 'Baked salmon with greens',
                    kcal: '420 kcal',
                    detail: 'High in omega-3 · 34g protein · 25 min',
                    tags: const [('Omega-3 +1.1g', true), ('High protein', false)],
                    filled: true,
                  ),
                  const SizedBox(height: 12),
                  _recipeCard(
                    context,
                    title: 'Walnut & spinach salad',
                    kcal: '280 kcal',
                    detail: 'Plant-based omega-3 · 12g protein · 10 min',
                    tags: const [('Omega-3 +0.6g', true), ('Vegetarian', false)],
                    filled: false,
                  ),
                  const SizedBox(height: 18),
                  const Text('BASED ON YOUR GOALS', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _goalRow(context, 'Chicken & quinoa bowl', 'High protein · 390 kcal'),
                  const SizedBox(height: 10),
                  _goalRow(context, 'Chia seed yogurt bowl', 'Omega-3 · 210 kcal'),
                ],
              ),
            ),
            const AppBottomNav(currentIndex: 2),
          ],
        ),
      ),
    );
  }

  Widget _recipeCard(BuildContext context, {required String title, required String kcal, required String detail, required List<(String, bool)> tags, required bool filled}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => Navigator.pushNamed(context, '/recipe-detail'),
            child: Container(height: 120, color: AppColors.chipBg),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => Navigator.pushNamed(context, '/recipe-detail'),
                      child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                    Text(kcal, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: tags.map((t) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: t.$2 ? const Color(0xFFE7F0EA) : AppColors.chipBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(t.$1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: t.$2 ? AppColors.green : AppColors.textSecondary)),
                  )).toList(),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: filled
                      ? ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          onPressed: () => Navigator.pushNamed(context, '/food-log'),
                          child: const Text('Log this meal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                        )
                      : OutlinedButton(
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.green), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          onPressed: () => Navigator.pushNamed(context, '/food-log'),
                          child: const Text('Log this meal', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _goalRow(BuildContext context, String title, String detail) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(12))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/food-log'),
            child: const Text('Add', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
