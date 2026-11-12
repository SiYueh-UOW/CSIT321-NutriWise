import 'package:flutter/material.dart';
import '../theme.dart';

/// Recipe Detail. Covers US#57 (why recommended), #63-66 (view/save/
/// add-to-log/delete a recipe).
class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key});

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete this recipe?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pushNamedAndRemoveUntil(context, '/recipe-search', (r) => false);
            },
            child: const Text('Delete', style: TextStyle(color: Color(0xFFC35A36), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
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
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.arrow_back_ios_new, size: 15),
                    ),
                  ),
                  const Spacer(),
                  // US#62 — edit this recipe
                  InkWell(
                    onTap: () => Navigator.pushNamed(context, '/recipe-create'),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.edit_outlined, size: 16),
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
                    width: double.infinity, height: 160,
                    decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(18)),
                  ),
                  const SizedBox(height: 16),
                  const Text('Baked salmon with greens', style: TextStyle(fontFamily: 'Fraunces', fontSize: 21, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  const Text('420 kcal · 34g protein · 25 min', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  const SizedBox(height: 14),
                  // US#57 — why this was recommended
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: const Color(0xFFE7F0EA), borderRadius: BorderRadius.circular(14)),
                    child: const Row(
                      children: [
                        Icon(Icons.auto_awesome, size: 16, color: AppColors.green),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Recommended because it\'s high in omega-3 and fits your remaining calories for today.',
                            style: TextStyle(fontSize: 12, color: AppColors.green, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    children: const [
                      _Tag(label: 'Omega-3 +1.1g'),
                      _Tag(label: 'High protein'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text('INGREDIENTS', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  const _Bullet('1 salmon fillet (180g)'),
                  const _Bullet('2 cups mixed greens'),
                  const _Bullet('1 tbsp olive oil'),
                  const _Bullet('Salt and pepper, to taste'),
                  const SizedBox(height: 20),
                  const Text('STEPS', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  const _Step(1, 'Preheat oven to 200°C.'),
                  const _Step(2, 'Season salmon with salt, pepper and olive oil.'),
                  const _Step(3, 'Bake for 15 minutes until cooked through.'),
                  const _Step(4, 'Serve over mixed greens.'),
                  const SizedBox(height: 20),
                  Center(
                    child: TextButton(
                      onPressed: () => _confirmDelete(context),
                      child: const Text('Delete this recipe', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFC35A36))),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.green), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          onPressed: () {},
                          child: const Text('Save recipe', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          onPressed: () => Navigator.pushNamed(context, '/food-log'),
                          child: const Text("Add to today's log", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                      ),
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

class _Tag extends StatelessWidget {
  final String label;
  const _Tag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: AppColors.chipBg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6, right: 10),
            child: Icon(Icons.circle, size: 5, color: AppColors.textMuted),
          ),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;
  const _Step(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22, height: 22,
            decoration: const BoxDecoration(color: AppColors.chipBg, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text('$number', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.green)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}
