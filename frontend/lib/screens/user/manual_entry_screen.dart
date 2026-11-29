import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/food.dart';
import '../../services/manual_food_service.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';
import 'log_food_screen.dart';

/// US#35 — create a user-private food in MySQL, then open the diary logger.
/// Nutrients are specified per 100 g, not per arbitrary serving.
class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _name = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _o3 = TextEditingController();
  final _o6 = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _kcal, _protein, _o3, _o6]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _requiredNumber(TextEditingController controller) {
    final value = double.tryParse(controller.text.trim());
    return value != null && value.isFinite && value >= 0 ? value : null;
  }

  /// Blank optional omega entries mean unknown (not zero).
  double? _optionalNumber(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) return null;
    return _requiredNumber(controller);
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim();
    final calories = _requiredNumber(_kcal);
    final protein = _requiredNumber(_protein);
    final omega3 = _optionalNumber(_o3);
    final omega6 = _optionalNumber(_o6);

    String? error;
    if (name.isEmpty) {
      error = 'Please enter a food name.';
    } else if (name.length > 255) {
      error = 'Food name must be 255 characters or fewer.';
    } else if (calories == null || protein == null) {
      error = 'Calories and protein must be valid, non-negative numbers.';
    } else if ((_o3.text.trim().isNotEmpty && omega3 == null) ||
        (_o6.text.trim().isNotEmpty && omega6 == null)) {
      error = 'Omega values must be non-negative numbers, or left blank if unknown.';
    } else if (calories! > 99999999 || protein! > 9999999 ||
        (omega3 != null && omega3 > 9999999) ||
        (omega6 != null && omega6 > 9999999)) {
      error = 'One of the nutrient amounts is too large.';
    }
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final saved = await ManualFoodService().createFood(
        accessToken: token,
        name: name,
        calories: calories!,
        protein: protein!,
        omega3: omega3,
        omega6: omega6,
      );
      if (!mounted) return;
      // Pass the real MySQL food ID into the existing food-log editor.
      // The editor persists the log through POST /food-logs.
      final food = Food(
        id: saved.id.toString(),
        name: saved.name,
        kcal: saved.calories,
        protein: saved.protein,
        omega3: saved.omega3 ?? 0,
        omega6: saved.omega6 ?? 0,
      );
      Navigator.pushReplacementNamed(
        context,
        '/log-food',
        arguments: LogFoodArgs(food: food),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save food: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _num(String label, TextEditingController controller, String suffix,
      {bool optional = false}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        fieldLabel(label),
        TextField(
          controller: controller,
          enabled: !_saving,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: fieldDecoration(
            optional ? 'Leave blank if unknown' : '0',
            suffix: suffix,
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Enter food manually'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text(
            'Enter values per 100 g from the nutrition label. '
            'Your manual foods are saved privately to your account.',
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          fieldLabel('Food name'),
          TextField(
            controller: _name,
            enabled: !_saving,
            maxLength: 255,
            decoration: fieldDecoration('e.g. Homemade laksa'),
          ),
          _num('Calories', _kcal, 'kcal'),
          _num('Protein', _protein, 'g'),
          _num('Omega-3 (optional)', _o3, 'g', optional: true),
          _num('Omega-6 (optional)', _o6, 'g', optional: true),
          const SizedBox(height: 24),
          ElevatedButton(
            style: primaryButtonStyle(),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save & log', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
