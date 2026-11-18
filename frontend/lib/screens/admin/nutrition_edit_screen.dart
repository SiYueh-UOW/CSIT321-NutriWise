import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../widgets/simple_form_screen.dart';
import '../../models/app_models.dart';

/// US#17 — Edit a food entry's nutritional values. Omega-3/6 may be left
/// blank (treated as unavailable, not zero); the other values are required
/// and must be non-negative numbers.
/// Expects the [FoodEntry] being edited as the route argument from
/// NutritionManagementScreen.
class NutritionEditScreen extends StatefulWidget {
  const NutritionEditScreen({super.key});

  @override
  State<NutritionEditScreen> createState() => _NutritionEditScreenState();
}

class _NutritionEditScreenState extends State<NutritionEditScreen> {
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _fatController;
  late final TextEditingController _omega3Controller;
  late final TextEditingController _omega6Controller;
  FoodEntry? _entry;
  bool _initialized = false;

  String? _caloriesError;
  String? _proteinError;
  String? _fatError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    _entry = ModalRoute.of(context)?.settings.arguments as FoodEntry?;
    _caloriesController = TextEditingController(text: _entry?.calories ?? '');
    _proteinController = TextEditingController(text: _entry?.protein ?? '');
    _fatController = TextEditingController(text: _entry?.fat ?? '');
    _omega3Controller = TextEditingController(text: _entry?.omega3 ?? '');
    _omega6Controller = TextEditingController(text: _entry?.omega6 ?? '');
  }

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
    // e.g. await ApiService.updateNutrition(_entry!.id, {...});

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final entryName = _entry?.name ?? 'Food Entry';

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
