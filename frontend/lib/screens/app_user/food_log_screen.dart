import 'package:flutter/material.dart';
import '../../theme.dart';

/// Log Food. Covers US#26 (search food), #32 (meal-type tagging),
/// #34/#35 (frequently logged + add), with entry to Food Entry Detail
/// (US#33, 36-38, 47-48) and a custom-food shortcut.
class FoodLogScreen extends StatefulWidget {
  const FoodLogScreen({super.key});

  @override
  State<FoodLogScreen> createState() => _FoodLogScreenState();
}

class _FoodLogScreenState extends State<FoodLogScreen> {
  int _mealChip = 0;
  int _itemsAdded = 3;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mealTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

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
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.cardBorder),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new, size: 15),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text('Log food', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  // US#26 — search bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppColors.cardBorder),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 14),
                        hintText: 'Search foods…',
                        prefixIcon: Icon(Icons.search, size: 18, color: AppColors.textMuted),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // US#32 — meal-type tagging
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: mealTypes.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final selected = i == _mealChip;
                        return ChoiceChip(
                          label: Text(mealTypes[i]),
                          selected: selected,
                          onSelected: (_) => setState(() => _mealChip = i),
                          selectedColor: AppColors.green,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppColors.textSecondary,
                          ),
                          side: BorderSide(color: selected ? AppColors.green : AppColors.cardBorder),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('SEARCH RESULTS', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _foodRow(context, 'Grilled chicken breast', '165 kcal · 31g protein', isFirstResult: true),
                  _foodRow(context, 'Steamed white rice', '130 kcal · 2.7g protein'),
                  _foodRow(context, 'Mixed greens salad', '45 kcal · 2g protein'),
                  const SizedBox(height: 18),
                  const Text('FREQUENTLY LOGGED', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  _foodRow(context, 'Oats with berries', '220 kcal · 7g protein'),
                  _foodRow(context, 'Greek yogurt', '100 kcal · 10g protein'),
                  const SizedBox(height: 14),
                  // custom food shortcut
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/food-entry-detail'),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.cardBorder, style: BorderStyle.solid),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: const Text('+ Create a custom food', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (r) => false),
                    child: Text('Done · $_itemsAdded items added', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _foodRow(BuildContext context, String name, String detail, {bool isFirstResult = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  isFirstResult
                      ? InkWell(
                          onTap: () => Navigator.pushNamed(context, '/food-entry-detail'),
                          child: Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.green)),
                        )
                      : Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(detail, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            InkWell(
              onTap: () => setState(() => _itemsAdded++),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 28, height: 28,
                decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.add, size: 16, color: AppColors.green),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
