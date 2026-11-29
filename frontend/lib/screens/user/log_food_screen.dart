import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/food.dart';
import '../../services/food_log_service.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';

class LogFoodArgs {
  /// A food selected from the food search screen (new log).
  final Food? food;

  /// Older screens may still pass local AppState logs.
  final FoodLog? editing;

  /// A saved log loaded from FastAPI/MySQL (edit log).
  final ApiFoodLog? editingSaved;

  const LogFoodArgs({this.food, this.editing, this.editingSaved});
}

/// US#32 log food, #33 serving size, #34 meal category, #37 edit log.
class LogFoodScreen extends StatefulWidget {
  const LogFoodScreen({super.key});

  @override
  State<LogFoodScreen> createState() => _LogFoodScreenState();
}

class _LogFoodScreenState extends State<LogFoodScreen> {
  final _gramsController = TextEditingController();

  Food? _food;
  FoodLog? _editing;
  ApiFoodLog? _editingSaved;
  Meal _meal = Meal.lunch;
  bool _init = false;
  bool _saving = false;

  bool get _isEditing => _editingSaved != null || _editing != null;
  String get _foodName => _editingSaved?.foodName ?? _food?.name ?? 'Food';
  String get _unit => _editingSaved?.servingUnit ?? 'g';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;

    final args = ModalRoute.of(context)!.settings.arguments as LogFoodArgs;
    _editingSaved = args.editingSaved;
    _editing = args.editing;
    _food = args.editing?.food ?? args.food;

    if (_editingSaved == null && _food == null) {
      throw StateError('No food or food log was provided.');
    }

    if (_editingSaved != null) {
      final saved = _editingSaved!;
      _gramsController.text = _quantityText(saved.quantity);
      _meal = Meal.values.firstWhere(
        (meal) => meal.name.toUpperCase() == saved.mealType.toUpperCase(),
        orElse: _defaultMeal,
      );
    } else {
      _gramsController.text =
          _quantityText(args.editing?.grams ?? 100);
      _meal = args.editing?.meal ?? _defaultMeal();
    }
  }

  String _quantityText(double quantity) =>
      quantity == quantity.roundToDouble()
          ? quantity.toStringAsFixed(0)
          : quantity.toString();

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

  // During editing, estimate the new nutrients by scaling the previous
  // database snapshot. FastAPI calculates the authoritative values on save.
  double _scaledSavedValue(double original, double amount) {
    final originalQuantity = _editingSaved!.quantity;
    if (originalQuantity <= 0) return 0;
    return original * amount / originalQuantity;
  }

  double _caloriesFor(double amount) => _editingSaved != null
      ? _scaledSavedValue(_editingSaved!.caloriesKcal, amount)
      : _food!.kcalFor(amount);

  double _proteinFor(double amount) => _editingSaved != null
      ? _scaledSavedValue(_editingSaved!.proteinG, amount)
      : _food!.proteinFor(amount);

  double _omega3For(double amount) => _editingSaved != null
      ? _scaledSavedValue(_editingSaved!.omega3G, amount)
      : _food!.omega3For(amount);

  double _omega6For(double amount) => _editingSaved != null
      ? _scaledSavedValue(_editingSaved!.omega6G, amount)
      : _food!.omega6For(amount);

  Future<void> _save() async {
    if (_saving) return;

    final quantity = _grams;
    if (!quantity.isFinite || quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter a serving amount above 0 $_unit')),
      );
      return;
    }

    // Keep compatibility with older local-only screens that open this editor.
    // The database-backed diary uses editingSaved instead.
    if (_editing != null && _editingSaved == null) {
      context.read<AppState>().updateLog(
            _editing!.id,
            grams: quantity,
            meal: _meal,
          );
      Navigator.pop(context);
      return;
    }

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }

    final saved = _editingSaved;
    int? foodId;
    if (saved == null) {
      foodId = int.tryParse(_food!.id);
      if (foodId == null || foodId <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This food is not linked to the MySQL database.'),
          ),
        );
        return;
      }
    }

    setState(() => _saving = true);

    try {
      if (saved != null) {
        final updatedLog = await FoodLogService().updateFoodLog(
          accessToken: token,
          logId: saved.id,
          quantity: quantity,
          mealType: _meal.name.toUpperCase(),
        );
        debugPrint('>>> FOOD LOG UPDATED IN MYSQL: ${updatedLog.id} <<<');

        if (!mounted) return;
        // Return success to the diary. The diary then refetches from MySQL.
        Navigator.pop(context, true);
      } else {
        final createdLog = await FoodLogService().createFoodLog(
          accessToken: token,
          foodId: foodId!,
          quantity: quantity,
          mealType: _meal.name.toUpperCase(),
        );
        debugPrint('>>> FOOD LOG SAVED TO MYSQL: ${createdLog['id']} <<<');

        if (!mounted) return;
        // Keep the existing demo dashboard updated until its backend
        // integration is done. MySQL is the source of truth for the diary.
        context.read<AppState>().addLog(_food!, quantity, _meal);
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/dashboard',
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint('>>> FOOD LOG SAVE/UPDATE ERROR: $e <<<');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save food log: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = _grams;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor(_isEditing ? 'Edit entry' : 'Log food'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(_foodName, style: AppTextStyles.heading.copyWith(fontSize: 22)),
          fieldLabel('Serving size'),
          TextField(
            controller: _gramsController,
            enabled: !_saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: fieldDecoration(_unit == 'servings' ? '1' : '100', suffix: _unit),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: (_unit == 'servings' ? [1, 2, 3, 4] : [50, 100, 150, 200])
                .map((v) => ActionChip(
                      label: Text('$v $_unit'),
                      onPressed: _saving
                          ? null
                          : () => setState(() => _gramsController.text = '$v'),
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
                      onSelected: _saving
                          ? null
                          : (_) => setState(() => _meal = m),
                    ))
                .toList(),
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _editingSaved != null
                      ? 'Estimated nutrition for this serving'
                      : 'Nutrition for this serving',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                _row('Calories', '${_caloriesFor(amount).toStringAsFixed(0)} kcal'),
                _row('Protein', '${_proteinFor(amount).toStringAsFixed(1)} g'),
                _row('Omega-3', '${_omega3For(amount).toStringAsFixed(2)} g'),
                _row('Omega-6', '${_omega6For(amount).toStringAsFixed(2)} g'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: primaryButtonStyle(),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _isEditing ? 'Save changes' : 'Add to log',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}
