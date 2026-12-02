import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_food_records_service.dart';
import '../../theme.dart';
import 'admin_food_custom_nutrients_screen.dart';
import '../../widgets/simple_form_screen.dart';
import '../../widgets/app_message.dart';

/// US#17 — Edit a real food entry's nutritional values.
/// Fetches the food by ID before editing so it never saves stale demo values.
class NutritionEditScreen extends StatefulWidget {
  const NutritionEditScreen({super.key});

  @override
  State<NutritionEditScreen> createState() => _NutritionEditScreenState();
}

class _NutritionEditScreenState extends State<NutritionEditScreen> {
  final _service = AdminFoodRecordsService();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _fatController = TextEditingController();
  final _omega3Controller = TextEditingController();
  final _omega6Controller = TextEditingController();
  final Map<String, String> _fieldErrors = {};

  AdminFoodRecord? _record;
  bool _initialized = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final argument = ModalRoute.of(context)?.settings.arguments;
    final id = argument is FoodEntry ? int.tryParse(argument.id) : null;
    if (id == null) {
      setState(() {
        _loading = false;
        _error = 'This food entry has no valid database ID.';
      });
      return;
    }
    _load(id);
  }

  Future<void> _load(int id) async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in as an administrator.';
      });
      return;
    }
    try {
      final record = await _service.getFood(token, id);
      if (!mounted) return;
      setState(() {
        _record = record;
        _loading = false;
        _error = null;
      });
      _caloriesController.text = AdminFoodRecord.displayNumber(record.caloriesKcal);
      _proteinController.text = AdminFoodRecord.displayNumber(record.proteinG, maxDecimals: 3);
      _fatController.text = record.fatG == null
          ? '' : AdminFoodRecord.displayNumber(record.fatG!, maxDecimals: 3);
      _omega3Controller.text = record.omega3G == null
          ? '' : AdminFoodRecord.displayNumber(record.omega3G!, maxDecimals: 3);
      _omega6Controller.text = record.omega6G == null
          ? '' : AdminFoodRecord.displayNumber(record.omega6G!, maxDecimals: 3);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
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

  double? _parse(String key, String text, String label,
      {required bool isRequired, int decimals = 3}) {
    final raw = text.trim();
    if (raw.isEmpty && !isRequired) return null;
    if (raw.isEmpty) {
      _fieldErrors[key] = '$label is required.';
      return null;
    }
    final n = double.tryParse(raw);
    if (n == null || !n.isFinite || n < 0) {
      _fieldErrors[key] = 'Enter a non-negative number.';
      return null;
    }
    final decimalPart = raw.split('.');
    if (decimalPart.length == 2 && decimalPart[1].length > decimals) {
      _fieldErrors[key] = 'Maximum $decimals decimal places.';
      return null;
    }
    // Matches the database's Numeric(10, 2/3) upper bounds approximately.
    if (n >= 10000000) {
      _fieldErrors[key] = 'Value is too large.';
      return null;
    }
    return n;
  }

  void _clearError(String key) {
    if (_fieldErrors.containsKey(key) || _error != null) {
      setState(() {
        _fieldErrors.remove(key);
        _error = null;
      });
    }
  }

  Future<void> _save() async {
    if (_saving || _loading || _record == null) return;
    _fieldErrors.clear();
    final calories = _parse('calories', _caloriesController.text, 'Calories', isRequired: true, decimals: 2);
    final protein = _parse('protein', _proteinController.text, 'Protein', isRequired: true);
    final fat = _parse('fat', _fatController.text, 'Fat', isRequired: false);
    final omega3 = _parse('omega3', _omega3Controller.text, 'Omega-3', isRequired: false);
    final omega6 = _parse('omega6', _omega6Controller.text, 'Omega-6', isRequired: false);
    if (_fieldErrors.isNotEmpty || calories == null || protein == null) {
      setState(() {});
      return;
    }
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Please log in as an administrator.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.updateNutrition(
        token,
        id: _record!.id,
        caloriesKcal: calories,
        proteinG: protein,
        fatG: fat,
        omega3G: omega3,
        omega6G: omega6,
      );
      if (!mounted) return;
      showSuccessMessage(context, 'Nutrition values updated.');
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Nutritional Info')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_record == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Nutritional Info')),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(_error ?? 'Food entry not found.', textAlign: TextAlign.center),
        )),
      );
    }
    final record = _record!;
    final serving = '${AdminFoodRecord.displayNumber(record.servingSize)} ${record.servingUnit}';
    return SimpleFormScreen(
      title: record.name,
      saveLabel: _saving ? 'Saving...' : 'Save',
      onSave: _saving ? () {} : _save,
      fields: [
        Text('VALUES PER $serving', style: AppTextStyles.label),
        const SizedBox(height: 2),
        if (_error != null)
          Text(_error!, style: const TextStyle(
            color: AppColors.orange, fontSize: 12,
          )),
        AppFormField(
          label: 'Calories (kcal)',
          hint: '0',
          controller: _caloriesController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _fieldErrors['calories'],
          onChanged: (_) => _clearError('calories'),
        ),
        AppFormField(
          label: 'Protein (g)',
          hint: '0',
          controller: _proteinController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _fieldErrors['protein'],
          onChanged: (_) => _clearError('protein'),
        ),
        AppFormField(
          label: 'Fat (g)',
          hint: 'Leave blank if unavailable',
          controller: _fatController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _fieldErrors['fat'],
          onChanged: (_) => _clearError('fat'),
        ),
        AppFormField(
          label: 'Omega-3 (g)',
          hint: 'Leave blank if unavailable',
          controller: _omega3Controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _fieldErrors['omega3'],
          onChanged: (_) => _clearError('omega3'),
        ),
        AppFormField(
          label: 'Omega-6 (g)',
          hint: 'Leave blank if unavailable',
          controller: _omega6Controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _fieldErrors['omega6'],
          onChanged: (_) => _clearError('omega6'),
        ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          icon: const Icon(Icons.tune, size: 18),
          label: const Text('Edit custom nutrients (e.g. Vitamin D)'),
          onPressed: _saving ? null : () async {
            await Navigator.push(context, MaterialPageRoute<bool>(
              builder: (_) => AdminFoodCustomNutrientsScreen(foodId: record.id),
            ));
          },
        ),
        const Text(
          'Fat and omega-3/omega-6 are optional. A blank value is saved as '
          'unavailable, not zero. Updates affect future food selections; '
          'historical food logs are not changed.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.5),
        ),
      ],
    );
  }
}
