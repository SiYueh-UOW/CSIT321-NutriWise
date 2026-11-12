import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/simple_form_screen.dart';

/// Create/Edit Recipe. Covers US#61-62: name, prep time, ingredients,
/// steps, with nutrition auto-calculated from ingredients.
class RecipeCreateScreen extends StatefulWidget {
  const RecipeCreateScreen({super.key});

  @override
  State<RecipeCreateScreen> createState() => _RecipeCreateScreenState();
}

class _RecipeCreateScreenState extends State<RecipeCreateScreen> {
  final _nameController = TextEditingController();
  final _prepTimeController = TextEditingController();
  final _stepsController = TextEditingController();
  final List<TextEditingController> _ingredientControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _prepTimeController.dispose();
    _stepsController.dispose();
    for (final c in _ingredientControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addIngredient() {
    setState(() => _ingredientControllers.add(TextEditingController()));
  }

  void _handleSave() {
    // TODO: call the backend to save the recipe (name, prep time,
    // ingredients, steps); nutrition values are auto-calculated server-side
    // from the ingredient list.
    Navigator.pushNamed(context, '/recipe-detail');
  }

  @override
  Widget build(BuildContext context) {
    return SimpleFormScreen(
      title: 'Create recipe',
      onSave: _handleSave,
      fields: [
        AppFormField(label: 'Recipe name', hint: 'e.g. Baked salmon with greens', controller: _nameController),
        AppFormField(label: 'Prep time (minutes)', hint: '25', controller: _prepTimeController, keyboardType: TextInputType.number),
        const Text('INGREDIENTS', style: AppTextStyles.label),
        const SizedBox(height: 10),
        ...List.generate(_ingredientControllers.length, (i) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: _ingredientControllers[i],
            decoration: InputDecoration(
              hintText: 'e.g. 1 salmon fillet (180g)',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
            ),
          ),
        )),
        InkWell(
          onTap: _addIngredient,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(border: Border.all(color: AppColors.cardBorder), borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: const Text('+ Add ingredient', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          ),
        ),
        const SizedBox(height: 16),
        const Text('STEPS', style: AppTextStyles.label),
        const SizedBox(height: 10),
        TextField(
          controller: _stepsController,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: 'Describe each step, one per line…',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Calories and nutrients for this recipe are calculated automatically from your ingredient list.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
