import 'package:flutter/material.dart';
import '../../theme.dart';

/// Food Entry Detail — view/edit a single logged food entry: serving size,
/// meal-type, favourite toggle, nutrition breakdown, remove from log.
/// Covers US#33, #36-38, #47-48.
class FoodEntryDetailScreen extends StatefulWidget {
  const FoodEntryDetailScreen({super.key});

  @override
  State<FoodEntryDetailScreen> createState() => _FoodEntryDetailScreenState();
}

class _FoodEntryDetailScreenState extends State<FoodEntryDetailScreen> {
  bool _favourite = true; // US#47-48 — favourite this food
  int _mealChip = 0;
  final _servingController = TextEditingController(text: '1');
  String _unit = 'serving';

  @override
  void dispose() {
    _servingController.dispose();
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
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.arrow_back_ios_new, size: 15),
                    ),
                  ),
                  const Spacer(),
                  // US#47-48 — favourite this food entry
                  InkWell(
                    onTap: () => setState(() => _favourite = !_favourite),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(10)),
                      child: Icon(_favourite ? Icons.star : Icons.star_border, size: 18, color: AppColors.orange),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  const Text('Grilled salmon', style: TextStyle(fontFamily: 'Fraunces', fontSize: 22, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 18),
                  const Text('MEAL TYPE', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(mealTypes.length, (i) {
                      final selected = i == _mealChip;
                      return ChoiceChip(
                        label: Text(mealTypes[i]),
                        selected: selected,
                        onSelected: (_) => setState(() => _mealChip = i),
                        selectedColor: AppColors.green,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.textSecondary),
                        side: BorderSide(color: selected ? AppColors.green : AppColors.cardBorder),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  const Text('SERVING SIZE', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _servingController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(12)),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _unit,
                              isExpanded: true,
                              items: const ['serving', 'g', 'oz', 'cup'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                              onChanged: (v) => setState(() => _unit = v ?? _unit),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text('NUTRITION FOR THIS ENTRY', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: const [
                        _NutrientRow(label: 'Calories', value: '350 kcal'),
                        _NutrientRow(label: 'Protein', value: '34 g'),
                        _NutrientRow(label: 'Omega-3', value: '1.1 g'),
                        _NutrientRow(label: 'Omega-6', value: '0.4 g', isLast: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  // US#36 — remove this entry from today's log
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Remove from today\'s log', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFC35A36))),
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
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (r) => false),
                    child: const Text('Save to log', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutrientRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;
  const _NutrientRow({required this.label, required this.value, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
