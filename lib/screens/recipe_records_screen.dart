import 'package:flutter/material.dart';
import '../theme.dart';

/// US#14 — Manage Recipe Records. Same tabbed "Records" destination as
/// Food Records (US#13), just the other tab.
class RecipeRecordsScreen extends StatelessWidget {
  const RecipeRecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: 1,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: const Text('Records', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
          bottom: TabBar(
            labelColor: AppColors.green,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.green,
            tabs: const [
              Tab(text: 'Food · US#13'),
              Tab(text: 'Recipe · US#14'),
            ],
            onTap: (i) {
              if (i == 0) Navigator.pushReplacementNamed(context, '/food-records');
            },
          ),
        ),
        body: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          itemCount: 6,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final needsReview = i % 3 == 0;
            return Container(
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
                        Text('Recipe Record #$i', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(height: 2),
                        const Text('Submitted by user_7', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  if (needsReview)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.orange.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                      child: const Text('Needs review', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.orange)),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
