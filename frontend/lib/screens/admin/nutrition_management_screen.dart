import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// US#17 — Update Nutritional Information: search/select a food entry,
/// then edit its nutrient values on NutritionEditScreen.
class NutritionManagementScreen extends StatelessWidget {
  const NutritionManagementScreen({super.key});

  // TODO: replace with the real food-entry search results from the backend.
  static const List<FoodEntry> _entries = [
    FoodEntry(id: 'f1', name: 'Grilled Chicken Breast', calories: '165', protein: '31', fat: '3.6'),
    FoodEntry(id: 'f2', name: 'Salmon Fillet', calories: '208', protein: '20', fat: '13'),
    FoodEntry(id: 'f3', name: 'Brown Rice', calories: '112', protein: '2.6', fat: '0.9'),
    FoodEntry(id: 'f4', name: 'Avocado', calories: '160', protein: '2', fat: '15'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Nutritional Info', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              // TODO: wire this up to filter/search the food entries from the backend.
              decoration: InputDecoration(
                hintText: 'Search food entries',
                prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textMuted),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                itemCount: _entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final entry = _entries[i];
                  return InkWell(
                    onTap: () => Navigator.pushNamed(context, '/nutrition-edit', arguments: entry),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.cardBorder),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(entry.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                          const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
