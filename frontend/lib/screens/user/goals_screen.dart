import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/food.dart';
import '../../services/goals_service.dart';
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
  // These names match the options seeded in the MySQL database.
  static const _dietOptions = [
    'Vegetarian', 'Vegan', 'Pescatarian', 'Halal', 'Gluten-free', 'Low-carb',
  ];
  static const _allergyOptions = [
    'Peanuts', 'Tree nuts', 'Dairy', 'Eggs', 'Shellfish', 'Fish', 'Soy', 'Gluten',
  ];

  late final TextEditingController _cal;
  late final TextEditingController _pro;
  late final TextEditingController _water;
  Set<String> _diets = {};
  Set<String> _allergies = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cal = TextEditingController();
    _pro = TextEditingController();
    _water = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadGoals());
  }

  @override
  void dispose() {
    _cal.dispose();
    _pro.dispose();
    _water.dispose();
    super.dispose();
  }

  Future<void> _loadGoals() async {
    if (!mounted) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in again.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final saved = await GoalsService().getGoals(token);
      if (!mounted) return;
      setState(() {
        _cal.text = '${saved['calories']}';
        _pro.text = '${saved['protein_g']}';
        _water.text = '${saved['water_ml']}';
        _diets = (saved['diets'] as List<dynamic>).cast<String>().toSet();
        _allergies =
            (saved['allergies'] as List<dynamic>).cast<String>().toSet();
        _loading = false;
      });
    } catch (e) {
      debugPrint('Goals load error: $e');
      if (!mounted) return;
      setState(() {
        _error = 'Unable to load your saved goals. Check FastAPI and retry.';
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    if (_loading || _saving) return;

    final cal = int.tryParse(_cal.text.trim());
    final pro = int.tryParse(_pro.text.trim());
    final water = int.tryParse(_water.text.trim());

    // Match the validation bounds in FastAPI's GoalsIn schema.
    if (cal == null || cal < 1 || cal > 20000 ||
        pro == null || pro < 1 || pro > 1000 ||
        water == null || water < 1 || water > 20000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid goals: 1-20000 kcal, '
              '1-1000 g protein, and 1-20000 ml water.'),
        ),
      );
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
      // Only update local state AFTER MySQL confirms the save.
      final saved = await GoalsService().updateGoals(
        accessToken: token,
        calories: cal,
        proteinG: pro,
        waterMl: water,
        diets: _diets,
        allergies: _allergies,
      );
      if (!mounted) return;

      context.read<AppState>().updateGoals(UserGoals(
        calories: (saved['calories'] as num).toInt(),
        proteinG: (saved['protein_g'] as num).toInt(),
        waterMl: (saved['water_ml'] as num).toInt(),
        diets: (saved['diets'] as List<dynamic>).cast<String>().toSet(),
        allergies:
            (saved['allergies'] as List<dynamic>).cast<String>().toSet(),
      ));

      debugPrint('>>> GOALS SAVED TO MYSQL <<<');
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Goals save error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save goals: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _chips(List<String> options, Set<String> selected) => Wrap(
        spacing: 8,
        runSpacing: 4,
        children: options
            .map((option) => FilterChip(
                  label: Text(option),
                  selected: selected.contains(option),
                  selectedColor: AppColors.chipBg,
                  onSelected: _saving || _loading
                      ? null
                      : (value) => setState(() {
                            if (value) {
                              selected.add(option);
                            } else {
                              selected.remove(option);
                            }
                          }),
                ))
            .toList(),
      );

  Widget _numField(
    String label,
    TextEditingController controller,
    String suffix,
  ) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fieldLabel(label),
          TextField(
            controller: controller,
            enabled: !_saving && !_loading,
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
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _loadGoals,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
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
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
    );
  }
}
