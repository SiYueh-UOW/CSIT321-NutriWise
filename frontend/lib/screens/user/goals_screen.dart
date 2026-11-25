import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/food.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';

/// US#27 calorie goal, #28 protein goal, #29 water goal,
/// #30 dietary preferences, #31 food allergies.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  static const _dietOptions = [
    'Vegetarian', 'Vegan', 'Pescatarian', 'Halal', 'Gluten-free', 'Low-carb',
  ];
  static const _allergyOptions = [
    'Peanuts', 'Tree nuts', 'Dairy', 'Eggs', 'Shellfish', 'Fish', 'Soy', 'Gluten',
  ];

  late final TextEditingController _cal;
  late final TextEditingController _pro;
  late final TextEditingController _water;
  late Set<String> _diets;
  late Set<String> _allergies;

  @override
  void initState() {
    super.initState();
    final g = context.read<AppState>().goals;
    _cal = TextEditingController(text: '${g.calories}');
    _pro = TextEditingController(text: '${g.proteinG}');
    _water = TextEditingController(text: '${g.waterMl}');
    _diets = {...g.diets};
    _allergies = {...g.allergies};
  }

  @override
  void dispose() {
    _cal.dispose();
    _pro.dispose();
    _water.dispose();
    super.dispose();
  }

  void _save() {
    final cal = int.tryParse(_cal.text) ?? 0;
    final pro = int.tryParse(_pro.text) ?? 0;
    final water = int.tryParse(_water.text) ?? 0;
    if (cal <= 0 || pro <= 0 || water <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Goals must be greater than 0')));
      return;
    }
    context.read<AppState>().updateGoals(UserGoals(
          calories: cal,
          proteinG: pro,
          waterMl: water,
          diets: _diets,
          allergies: _allergies,
        ));
    Navigator.pop(context);
  }

  Widget _chips(List<String> options, Set<String> selected) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: options
            .map((o) => FilterChip(
                  label: Text(o),
                  selected: selected.contains(o),
                  selectedColor: AppColors.chipBg,
                  onSelected: (v) => setState(() => v ? selected.add(o) : selected.remove(o)),
                ))
            .toList(),
      );

  Widget _numField(String label, TextEditingController c, String suffix) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fieldLabel(label),
          TextField(
            controller: c,
            keyboardType: TextInputType.number,
            decoration: fieldDecoration('', suffix: suffix),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor('Goals & preferences'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          _numField('Daily calorie goal', _cal, 'kcal'),
          _numField('Daily protein goal', _pro, 'g'),
          _numField('Daily water goal', _water, 'ml'),
          fieldLabel('Dietary preferences'),
          _chips(_dietOptions, _diets),
          fieldLabel('Food allergies'),
          _chips(_allergyOptions, _allergies),
          const SizedBox(height: 24),
          ElevatedButton(
            style: primaryButtonStyle(),
            onPressed: _save,
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
