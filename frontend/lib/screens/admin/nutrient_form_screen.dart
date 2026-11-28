import 'package:flutter/material.dart';

import '../../models/app_models.dart';
import '../../theme.dart';

/// US#18, stage 1. Read-only information until a dynamic nutrient schema
/// and all affected food-log/report/user UI paths are implemented.
/// Keeping the original routes avoids breaking the existing app_router.dart.
class NutrientFormScreen extends StatelessWidget {
  final bool isEdit;
  const NutrientFormScreen({super.key, this.isEdit = false});

  @override
  Widget build(BuildContext context) {
    final argument = ModalRoute.of(context)?.settings.arguments;
    final Nutrient? nutrient = argument is Nutrient ? argument : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(
          isEdit ? 'Nutrient details' : 'Add nutrient',
          style: const TextStyle(
            color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 17,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    if (nutrient != null) ...[
                      _field('Nutrient name', nutrient.name),
                      const SizedBox(height: 14),
                      _field('Unit', nutrient.unit),
                      const SizedBox(height: 14),
                      _field('Value requirement',
                          nutrient.required ? 'Required' : 'Optional (nullable)'),
                      const SizedBox(height: 18),
                    ],
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.cardAltBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'NutriWise currently stores nutrients in fixed database '
                        'columns and uses predefined calculations. Adding or '
                        'editing a nutrient definition requires changes to '
                        'the database, API, food-log snapshots, reports and '
                        'user-facing screens. This page is read-only so a '
                        'change cannot appear to save without actually '
                        'affecting tracking.',
                        style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary, height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Back',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.cardBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(value, style: const TextStyle(fontSize: 13)),
        ),
      ],
    );
  }
}
