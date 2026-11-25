import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/app_bottom_nav.dart';

/// App User Home / Dashboard.
/// Covers US#2 (dashboard pattern), #42-46 (calorie/protein/omega tracking),
/// #49 (daily summary), #50 (water — via the Water card), #51 (daily progress),
/// #55 (omega-3-rich recommendation teaser).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TODAY', style: AppTextStyles.label),
                      SizedBox(height: 2),
                      Text('Tue, 11 Nov · 8:42 AM', style: TextStyle(
                        fontFamily: 'Fraunces', fontSize: 21, fontWeight: FontWeight.w600,
                      )),
                    ],
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pushNamed(context, '/notifications'),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.cardBorder),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.notifications_none, size: 18, color: AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                children: [
                  // US#42/#43 — daily calorie tracking + remaining calories
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(20)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const [
                            Text('Calories', style: TextStyle(fontSize: 13, color: Colors.white70)),
                            Text('Target 2,000 kcal', style: TextStyle(fontSize: 13, color: Colors.white70)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        RichText(
                          text: const TextSpan(
                            children: [
                              TextSpan(text: '1,450 ', style: TextStyle(fontFamily: 'Fraunces', fontSize: 36, fontWeight: FontWeight.w600, color: Colors.white)),
                              TextSpan(text: 'kcal eaten', style: TextStyle(fontSize: 16, color: Colors.white70)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: 0.72,
                            minHeight: 8,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            valueColor: const AlwaysStoppedAnimation(Colors.white),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text('550 kcal remaining today', style: TextStyle(fontSize: 12, color: Colors.white70)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // US#44-46 — protein/omega-3/omega-6 tracking
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.55,
                    children: [
                      _macroCard('PROTEIN', '68g', '90g', 0.76, AppColors.green),
                      InkWell(
                        onTap: () => Navigator.pushNamed(context, '/log-water'),
                        child: _macroCard('WATER', '1.4L', '2.0L', 0.70, AppColors.orange),
                      ),
                      _macroCard('OMEGA-3', '0.9g', '1.6g', 0.56, AppColors.green),
                      _macroCard('OMEGA-6', '8.1g', '12g', 0.68, AppColors.green),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Today's meals", style: TextStyle(fontFamily: 'Fraunces', fontSize: 17, fontWeight: FontWeight.w600)),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(context, '/food-log'),
                        child: const Text('+ Add food', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  // US#37/#38 — tap a meal to view/edit/delete (Food Entry Detail)
                  _mealRow(context, 'Breakfast', '320 kcal', 'Oats with berries · Greek yogurt'),
                  const SizedBox(height: 10),
                  _mealRow(context, 'Lunch', '610 kcal', 'Grilled salmon · brown rice · broccoli'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppColors.cardBorder, style: BorderStyle.solid),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Dinner — not logged yet', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                        TextButton(
                          onPressed: () => Navigator.pushNamed(context, '/food-log'),
                          child: const Text('Add', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _mealRow(context, 'Snacks', '520 kcal', 'Almonds · apple'),
                  const SizedBox(height: 20),
                  // US#55 — recommend omega-3-rich meals teaser
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/recommendations'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: AppColors.orange, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.star, size: 18, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Low on omega-3 today', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text('See meals that can help', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // US#60 — Recipes entry point
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/recipe-search'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.cardBorder),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.menu_book_outlined, size: 18, color: AppColors.green),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Browse recipes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                Text('Search, save and create your own recipes', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const AppBottomNav(currentIndex: 0),
          ],
        ),
      ),
    );
  }

  Widget _macroCard(String label, String value, String target, double progress, Color barColor) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.label),
          const SizedBox(height: 4),
          RichText(text: TextSpan(
            children: [
              TextSpan(text: '$value ', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              TextSpan(text: '/ $target', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          )),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress, minHeight: 6, backgroundColor: AppColors.chipBg, valueColor: AlwaysStoppedAnimation(barColor)),
          ),
        ],
      ),
    );
  }

  Widget _mealRow(BuildContext context, String title, String kcal, String subtitle) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, '/food-entry-detail'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                Text(kcal, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
