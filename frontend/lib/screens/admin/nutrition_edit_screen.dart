import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';

/// US#17 — Edit a food entry's nutritional values. Omega-3/6 may be left
/// blank (treated as unavailable, not zero); the other values are required
/// and must be non-negative numbers.
class NutritionEditScreen extends StatefulWidget {
  const NutritionEditScreen({super.key});

  @override
  State<NutritionEditScreen> createState() => _NutritionEditScreenState();
}

class _NutritionEditScreenState extends State<NutritionEditScreen> {
  // TODO: pre-fill these from the selected food entry's current values
  // (the entry name is passed in as the route argument from
  // NutritionManagementScreen).
  final _caloriesController = TextEditingController(text: '165');
  final _proteinController = TextEditingController(text: '31');
  final _fatController = TextEditingController(text: '3.6');
  final _omega3Controller = TextEditingController();
  final _omega6Controller = TextEditingController();

  String? _caloriesError;
  String? _proteinError;
  String? _fatError;

  @override
  void dispose() {
    _caloriesController.dispose();
    _proteinController.dispose();
    _fatController.dispose();
    _omega3Controller.dispose();
    _omega6Controller.dispose();
    super.dispose();
  }

  // Required values must be present and a non-negative number.
  String? _validateRequired(String value) {
    if (value.trim().isEmpty) return 'Required';
    final n = num.tryParse(value);
    if (n == null || n < 0) return 'Enter a valid number';
    return null;
  }

  void _handleSave(BuildContext context) {
    setState(() {
      _caloriesError = _validateRequired(_caloriesController.text);
      _proteinError = _validateRequired(_proteinController.text);
      _fatError = _validateRequired(_fatController.text);
    });
    if (_caloriesError != null || _proteinError != null || _fatError != null) return;

    // TODO: call backend to update this food entry's nutritional values:
    //   calories, protein, fat (required numbers)
    //   omega3/omega6 (nullable — send null if left blank, not 0)
    // e.g. await ApiService.updateNutrition(entryId, {...});

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final entryName = ModalRoute.of(context)?.settings.arguments as String? ?? 'Food Entry';

    return SimpleFormScreen(
      title: entryName,
      saveLabel: 'Save',
      onSave: () => _handleSave(context),
      fields: [
        const Text('VALUES PER 100G', style: AppTextStyles.label),
        const SizedBox(height: 2),
        AppFormField(
          label: 'Calories (kcal)',
          hint: '0',
          controller: _caloriesController,
          keyboardType: TextInputType.number,
          errorText: _caloriesError,
        ),
        AppFormField(
          label: 'Protein (g)',
          hint: '0',
          controller: _proteinController,
          keyboardType: TextInputType.number,
          errorText: _proteinError,
        ),
        AppFormField(
          label: 'Fat (g)',
          hint: '0',
          controller: _fatController,
          keyboardType: TextInputType.number,
          errorText: _fatError,
        ),
        AppFormField(
          label: 'Omega-3 (g)',
          hint: 'Leave blank if unavailable',
          controller: _omega3Controller,
          keyboardType: TextInputType.number,
        ),
        AppFormField(
          label: 'Omega-6 (g)',
          hint: 'Leave blank if unavailable',
          controller: _omega6Controller,
          keyboardType: TextInputType.number,
        ),
        const Text(
          "Omega-3/6 can be left blank — the app treats it as unavailable rather than zero.",
          style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.5),
        ),
      ],
    );
  }
}
