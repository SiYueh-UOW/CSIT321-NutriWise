import 'package:flutter/material.dart';
import '../theme.dart';

/// Recipes — Search / My Recipes. Covers US#60 (search/create entry point).
class RecipeSearchScreen extends StatefulWidget {
  const RecipeSearchScreen({super.key});

  @override
  State<RecipeSearchScreen> createState() => _RecipeSearchScreenState();
}

class _RecipeSearchScreenState extends State<RecipeSearchScreen> {
  int _tab = 0; // 0 = Discover, 1 = My recipes
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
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
                  const Expanded(child: Text('Recipes', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600))),
                  // US#61 — create a new recipe
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/recipe-create'),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: AppColors.green, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.add, size: 18, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(14)),
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                        hintText: 'Search recipes…',
                        prefixIcon: Icon(Icons.search, size: 18, color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(10)),
                    child: Row(
                      children: [
                        Expanded(child: _tabButton('Discover', 0)),
                        Expanded(child: _tabButton('My recipes', 1)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _recipeCard(context, 'Baked salmon with greens', '420 kcal · 25 min', const ['Omega-3', 'High protein']),
                  const SizedBox(height: 12),
                  _recipeCard(context, 'Walnut & spinach salad', '280 kcal · 10 min', const ['Omega-3', 'Vegetarian']),
                  const SizedBox(height: 12),
                  _recipeCard(context, 'Chicken & quinoa bowl', '390 kcal · 20 min', const ['High protein']),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton(String label, int index) {
    final selected = index == _tab;
    return InkWell(
      onTap: () => setState(() => _tab = index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: selected ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(8)),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? AppColors.textPrimary : AppColors.textMuted)),
      ),
    );
  }

  Widget _recipeCard(BuildContext context, String title, String detail, List<String> tags) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, '/recipe-detail'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Container(width: 90, height: 90, color: AppColors.chipBg),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: tags.map((t) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(999)),
                        child: Text(t, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                      )).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
