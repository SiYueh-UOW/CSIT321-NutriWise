import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/recipe_library_service.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';

/// US#61/62/63: MySQL-backed recipe create/edit using the real Foods library.
/// Existing demo RecipeCreateScreen is not changed.
class RecipeEditScreen extends StatefulWidget {
  final LibraryRecipe? initialRecipe;
  const RecipeEditScreen({super.key, this.initialRecipe});

  @override
  State<RecipeEditScreen> createState() => _RecipeEditScreenState();
}

class _RecipeEditScreenState extends State<RecipeEditScreen> {
  static const _dietOptions = ['Vegetarian', 'Vegan', 'Pescatarian'];
  final _service = RecipeLibraryService();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _instructions = TextEditingController();
  final _servings = TextEditingController(text: '1');
  final List<DraftRecipeIngredient> _ingredients = [];
  final Set<String> _diets = {};

  List<RecipeFood> _foods = [];
  bool _loading = true;
  bool _saving = false;
  String? _foodError;

  @override
  void initState() {
    super.initState();
    final existing = widget.initialRecipe;
    if (existing != null) {
      _name.text = existing.name;
      _description.text = existing.description;
      _instructions.text = existing.instructions;
      _servings.text = '${existing.servings}';
      _diets.addAll(existing.diets);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFoods());
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _instructions.dispose();
    _servings.dispose();
    super.dispose();
  }

  String? get _token => context.read<AuthState>().accessToken;
  int get _servingCount => int.tryParse(_servings.text) ?? 0;

  Future<void> _loadFoods() async {
    final token = _token;
    if (token == null || token.isEmpty) {
      setState(() { _loading = false; _foodError = 'Please log in again.'; });
      return;
    }
    setState(() { _loading = true; _foodError = null; });
    try {
      final foods = await _service.getFoods(token);
      if (!mounted) return;
      final existing = widget.initialRecipe;
      final selections = <DraftRecipeIngredient>[];
      if (existing != null) {
        for (final entry in existing.ingredients) {
          final matching = foods.where((f) => f.id == entry.foodId).toList();
          if (matching.isEmpty) {
            throw Exception('Ingredient ${entry.foodName} is missing from the food library.');
          }
          selections.add(DraftRecipeIngredient(
            food: matching.first, quantity: entry.quantity,
          ));
        }
      }
      setState(() {
        _foods = foods;
        _ingredients
          ..clear()
          ..addAll(selections);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _foodError = '$error'; });
    }
  }

  Future<double?> _askAmount(RecipeFood food) async {
    var raw = food.defaultServingSize.toStringAsFixed(0);
    return showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(food.name),
        content: TextFormField(
          initialValue: raw,
          onChanged: (value) => raw = value,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: fieldDecoration('Quantity', suffix: food.servingUnit),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final entered = raw.trim();
              final qty = double.tryParse(entered);
              final valid = qty != null && qty.isFinite && qty > 0 &&
                  qty <= 100000 && RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(entered);
              if (!valid) {
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                  content: Text('Enter a positive quantity with up to 2 decimals.'),
                ));
                return;
              }
              Navigator.pop(ctx, qty);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _addIngredient() async {
    if (_foods.isEmpty) return;
    final food = await showModalBottomSheet<RecipeFood>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.75,
          child: _FoodPicker(foods: _foods),
        ),
      ),
    );
    if (food == null || !mounted) return;
    final amount = await _askAmount(food);
    if (amount == null || !mounted) return;
    setState(() => _ingredients.add(
      DraftRecipeIngredient(food: food, quantity: amount),
    ));
  }

  double _sum(double Function(RecipeFood) nutrient) => _ingredients.fold<double>(
    0, (sum, ingredient) => sum + nutrient(ingredient.food) *
        ingredient.quantity / ingredient.food.defaultServingSize,
  ) / (_servingCount > 0 ? _servingCount : 1);

  String _omegaPreview(double? Function(RecipeFood) nutrient) {
    if (_ingredients.any((entry) => nutrient(entry.food) == null)) {
      return 'Unknown';
    }
    return '${_sum((f) => nutrient(f) ?? 0).toStringAsFixed(2)} g';
  }

  Future<void> _save() async {
    if (_saving || _loading || _foodError != null) return;
    String? error;
    if (_name.text.trim().isEmpty) {
      error = 'Please enter a recipe name.';
    } else if (_servingCount < 1 || _servingCount > 100) {
      error = 'Servings must be between 1 and 100.';
    } else if (_ingredients.isEmpty) {
      error = 'Add at least one ingredient.';
    }
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final token = _token;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await _service.saveRecipe(
        token,
        _service.recipeBody(
          name: _name.text.trim(),
          description: _description.text.trim(),
          instructions: _instructions.text.trim(),
          servings: _servingCount,
          diets: _diets,
          ingredients: _ingredients,
        ),
        recipeId: widget.initialRecipe?.recipeId,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $err')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor(widget.initialRecipe == null ? 'New recipe' : 'Edit recipe'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _foodError != null
              ? Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_foodError!, textAlign: TextAlign.center),
                    TextButton(onPressed: _loadFoods, child: const Text('Retry')),
                  ],
                ))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    fieldLabel('Recipe name'),
                    TextField(controller: _name,
                      maxLength: 255,
                      decoration: fieldDecoration('e.g. Mum\'s chicken congee')),
                    fieldLabel('Description (optional)'),
                    TextField(controller: _description, maxLines: 2,
                      maxLength: 5000,
                      decoration: fieldDecoration('Describe your recipe')),
                    fieldLabel('Servings this recipe makes'),
                    TextField(controller: _servings,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: fieldDecoration('1')),
                    fieldLabel('Dietary tags (optional, self-reported)'),
                    Wrap(spacing: 8, runSpacing: 4, children: _dietOptions.map((option) =>
                      FilterChip(
                        label: Text(option),
                        selected: _diets.contains(option),
                        selectedColor: AppColors.chipBg,
                        onSelected: (selected) => setState(() {
                          if (selected) { _diets.add(option); }
                          else { _diets.remove(option); }
                        }),
                      ),
                    ).toList()),
                    const SizedBox(height: 12),
                    fieldLabel('Ingredients'),
                    for (var i = 0; i < _ingredients.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                          child: Row(children: [
                            Expanded(child: Text(
                              '${_ingredients[i].food.name} · '
                              '${_ingredients[i].quantity.toStringAsFixed(2)} '
                              '${_ingredients[i].food.servingUnit}',
                              style: const TextStyle(fontSize: 13))),
                            IconButton(
                              tooltip: 'Remove ingredient',
                              icon: const Icon(Icons.close, size: 18,
                                  color: AppColors.textMuted),
                              onPressed: _saving ? null : () => setState(
                                  () => _ingredients.removeAt(i)),
                            ),
                          ]),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _addIngredient,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.add, color: AppColors.green),
                      label: const Text('Add ingredient',
                        style: TextStyle(color: AppColors.green)),
                    ),
                    if (_ingredients.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      AppCard(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Nutrition per serving (preview)',
                            style: TextStyle(fontSize: 13,
                                fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          Text(
                            '${_sum((f) => f.caloriesKcal).toStringAsFixed(0)} kcal · '
                            '${_sum((f) => f.proteinG).toStringAsFixed(1)} g protein · '
                            '${_omegaPreview((f) => f.omega3G)} omega-3 · '
                            '${_omegaPreview((f) => f.omega6G)} omega-6',
                            style: const TextStyle(fontSize: 12,
                                color: AppColors.textSecondary, height: 1.4),
                          ),
                        ],
                      )),
                    ],
                    const SizedBox(height: 12),
                    fieldLabel('Cooking instructions'),
                    TextField(controller: _instructions, maxLines: 5,
                      maxLength: 16000,
                      decoration: fieldDecoration('Describe the steps to prepare the dish')),
                    const SizedBox(height: 12),
                    const Text(
                      'Nutrition is calculated by the backend from food records. '
                      'Allergen information is not verified. '
                      'Only add dietary tags you are confident apply.',
                      style: TextStyle(fontSize: 11,
                          color: AppColors.textSecondary, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: primaryButtonStyle(),
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(height: 20, width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(widget.initialRecipe == null
                              ? 'Save recipe' : 'Save changes',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
    );
  }
}

class _FoodPicker extends StatefulWidget {
  final List<RecipeFood> foods;
  const _FoodPicker({required this.foods});

  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final matching = widget.foods.where((f) =>
      f.name.toLowerCase().contains(_query.trim().toLowerCase())
    ).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: fieldDecoration('Search foods').copyWith(
            prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
          ),
        ),
      ),
      Expanded(child: ListView.builder(
        itemCount: matching.length,
        itemBuilder: (context, i) => ListTile(
          title: Text(matching[i].name),
          subtitle: Text(
            '${matching[i].caloriesKcal.toStringAsFixed(0)} kcal per '
            '${matching[i].defaultServingSize.toStringAsFixed(0)} '
            '${matching[i].servingUnit}',
          ),
          onTap: () => Navigator.pop(context, matching[i]),
        ),
      )),
    ]);
  }
}
