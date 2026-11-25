import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';
import 'log_food_screen.dart';

/// US#35 enter a food entry manually (values per 100 g, like a nutrition label).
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

  @override
  void dispose() {
    for (final c in [_name, _kcal, _protein, _o3, _o6]) {
      c.dispose();
    }
    super.dispose();
  }

  double _n(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  void _save() {
    if (_name.text.trim().isEmpty || _kcal.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Name and calories are required')));
      return;
    }
    final food = context.read<AppState>().addCustomFood(
          name: _name.text.trim(),
          kcal: _n(_kcal),
          protein: _n(_protein),
          omega3: _n(_o3),
          omega6: _n(_o6),
        );
    Navigator.pushReplacementNamed(context, '/log-food', arguments: LogFoodArgs(food: food));
  }

  Widget _num(String label, TextEditingController c, String suffix) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fieldLabel(label),
          TextField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: fieldDecoration('0', suffix: suffix),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Enter food manually'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text('Enter the values per 100 g (as on the nutrition label).',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          fieldLabel('Food name'),
          TextField(controller: _name, decoration: fieldDecoration('e.g. Homemade laksa')),
          _num('Calories', _kcal, 'kcal'),
          _num('Protein', _protein, 'g'),
          _num('Omega-3', _o3, 'g'),
          _num('Omega-6', _o6, 'g'),
          const SizedBox(height: 24),
          ElevatedButton(
            style: primaryButtonStyle(),
            onPressed: _save,
            child: const Text('Save & log', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
