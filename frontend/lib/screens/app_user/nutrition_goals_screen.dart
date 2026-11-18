import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// Nutrition Goals & Preferences. Covers US#27-31: daily targets, dietary
/// preference and food-allergy management.
class NutritionGoalsScreen extends StatefulWidget {
  const NutritionGoalsScreen({super.key});

  @override
  State<NutritionGoalsScreen> createState() => _NutritionGoalsScreenState();
}

class _NutritionGoalsScreenState extends State<NutritionGoalsScreen> {
  final _calorieController = TextEditingController(text: '2000');
  final _proteinController = TextEditingController(text: '90');
  final _waterController = TextEditingController(text: '2.0');
  String _dietaryPreference = 'No restriction';
  final Map<String, bool> _allergies = {
    'Peanuts': true,
    'Shellfish': true,
    'Dairy': false,
    'Eggs': false,
    'Gluten': false,
    'Soy': false,
  };

  @override
  void dispose() {
    _calorieController.dispose();
    _proteinController.dispose();
    _waterController.dispose();
    super.dispose();
  }

  void _handleSave() {
    // TODO: call the backend to save daily targets, dietary preference
    // and allergy list, then return to Account settings.
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Nutrition goals',
      onSave: _handleSave,
      fields: [
        const Text('DAILY TARGETS', style: AppTextStyles.label),
        const SizedBox(height: 10),
        AppFormField(label: 'Calories (kcal)', hint: '2000', controller: _calorieController, keyboardType: TextInputType.number),
        AppFormField(label: 'Protein (g)', hint: '90', controller: _proteinController, keyboardType: TextInputType.number),
        AppFormField(label: 'Water (L)', hint: '2.0', controller: _waterController, keyboardType: TextInputType.number),
        const SizedBox(height: 10),
        const Text('DIETARY PREFERENCE', style: AppTextStyles.label),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(12)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _dietaryPreference,
              isExpanded: true,
              items: const ['No restriction', 'Vegetarian', 'Vegan', 'Pescatarian', 'Halal', 'Keto']
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: (v) => setState(() => _dietaryPreference = v ?? _dietaryPreference),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text('FOOD ALLERGIES', style: AppTextStyles.label),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _allergies.keys.map((label) {
            final selected = _allergies[label]!;
            return FilterChip(
              label: Text(label),
              selected: selected,
              onSelected: (v) => setState(() => _allergies[label] = v),
              selectedColor: AppColors.green,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : AppColors.textSecondary),
              side: BorderSide(color: selected ? AppColors.green : AppColors.cardBorder),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        const Text(
          'Meals and recipes containing these allergens will be hidden from your recommendations.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
