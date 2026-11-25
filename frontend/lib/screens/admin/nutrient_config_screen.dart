import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// US#18 — Configure which nutrients the system tracks app-wide.
/// Adding one makes it trackable everywhere; removing one hides it from
/// new entries without deleting historical data (handled by the backend).
class NutrientConfigScreen extends StatelessWidget {
  const NutrientConfigScreen({super.key});

  // TODO: replace with the real list of supported nutrients from the backend.
  static const List<Nutrient> _nutrients = [
    Nutrient(id: 'n1', name: 'Calories', unit: 'kcal', required: true),
    Nutrient(id: 'n2', name: 'Protein', unit: 'g', required: true),
    Nutrient(id: 'n3', name: 'Omega-3', unit: 'g', required: false),
    Nutrient(id: 'n4', name: 'Omega-6', unit: 'g', required: false),
    Nutrient(id: 'n5', name: 'Water', unit: 'ml', required: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Supported Nutrients', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppColors.textPrimary),
            onPressed: () => Navigator.pushNamed(context, '/nutrient-add'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          Text('${_nutrients.length} NUTRIENTS TRACKED', style: AppTextStyles.label),
          const SizedBox(height: 10),
          for (final n in _nutrients) ...[
            Container(
              padding: const EdgeInsets.all(14),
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
                        Text(n.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('Unit: ${n.unit} · ${n.required ? 'Required' : 'Optional (nullable)'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  TextButton(
                    // TODO: treat items missing this nutrient as null in
                    // calculations rather than failing (per the alt flow),
                    // and show an error with retry if the save fails.
                    onPressed: () => Navigator.pushNamed(context, '/nutrient-edit', arguments: n),
                    child: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.green)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.cardAltBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Adding a nutrient here makes it trackable and displayable app-wide. Removing one hides it from new entries but does not delete historical data.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
