import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/food.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';

class LogFoodArgs {
  final Food? food;       // when adding
  final FoodLog? editing; // when editing an existing log
  const LogFoodArgs({this.food, this.editing});
}

/// US#32 log food, #33 serving size, #34 meal category, #37 edit log.
class LogFoodScreen extends StatefulWidget {
  const LogFoodScreen({super.key});

  @override
  State<LogFoodScreen> createState() => _LogFoodScreenState();
}

class _LogFoodScreenState extends State<LogFoodScreen> {
  final _gramsController = TextEditingController();
  late Food _food;
  FoodLog? _editing;
  Meal _meal = Meal.lunch;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final args = ModalRoute.of(context)!.settings.arguments as LogFoodArgs;
    _editing = args.editing;
    _food = args.editing?.food ?? args.food!;
    _gramsController.text = (args.editing?.grams ?? 100).toStringAsFixed(0);
    _meal = args.editing?.meal ?? _defaultMeal();
  }

  Meal _defaultMeal() {
    final h = DateTime.now().hour;
    if (h < 11) return Meal.breakfast;
    if (h < 15) return Meal.lunch;
    if (h < 21) return Meal.dinner;
    return Meal.snack;
  }

  @override
  void dispose() {
    _gramsController.dispose();
    super.dispose();
  }

  double get _grams => double.tryParse(_gramsController.text) ?? 0;

  void _save() {
    final g = _grams;
    if (g <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter a serving size above 0 g')));
      return;
    }
    final s = context.read<AppState>();
    if (_editing != null) {
      s.updateLog(_editing!.id, grams: g, meal: _meal);
      Navigator.pop(context);
    } else {
      s.addLog(_food, g, _meal);
      Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = _grams;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor(_editing != null ? 'Edit entry' : 'Log food'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(_food.name, style: AppTextStyles.heading.copyWith(fontSize: 22)),
          fieldLabel('Serving size'),
          TextField(
            controller: _gramsController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: fieldDecoration('100', suffix: 'g'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [50, 100, 150, 200]
                .map((v) => ActionChip(
                      label: Text('$v g'),
                      onPressed: () => setState(() => _gramsController.text = '$v'),
                    ))
                .toList(),
          ),
          fieldLabel('Meal'),
          Wrap(
            spacing: 8,
            children: Meal.values
                .map((m) => ChoiceChip(
                      label: Text(m.label),
                      selected: _meal == m,
                      selectedColor: AppColors.chipBg,
                      onSelected: (_) => setState(() => _meal = m),
                    ))
                .toList(),
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Nutrition for this serving',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                _row('Calories', '${_food.kcalFor(g).toStringAsFixed(0)} kcal'),
                _row('Protein', '${_food.proteinFor(g).toStringAsFixed(1)} g'),
                _row('Omega-3', '${_food.omega3For(g).toStringAsFixed(2)} g'),
                _row('Omega-6', '${_food.omega6For(g).toStringAsFixed(2)} g'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: primaryButtonStyle(),
            onPressed: _save,
            child: Text(_editing != null ? 'Save changes' : 'Add to log',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _row(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
