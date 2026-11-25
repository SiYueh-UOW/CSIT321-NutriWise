import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/food.dart';
import '../../models/recipe.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/app_widgets.dart';

/// US#61 create recipe, #62 add ingredients + quantities (nutrition is calculated),
/// #63 edit. Pass a Recipe as the route argument to edit it; no argument = new.
class RecipeEditScreen extends StatefulWidget {
  const RecipeEditScreen({super.key});

  @override
  State<RecipeEditScreen> createState() => _RecipeEditScreenState();
}

class _RecipeEditScreenState extends State<RecipeEditScreen> {
  static const _dietOptions = [
    'Vegetarian', 'Vegan', 'Pescatarian', 'Halal', 'Gluten-free', 'Low-carb',
  ];

  final _name = TextEditingController();
  final _servings = TextEditingController(text: '1');
  final List<RecipeIngredient> _ingredients = [];
  final Set<String> _diets = {};
  Recipe? _editing;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final arg = ModalRoute.of(context)!.settings.arguments;
    if (arg is Recipe) {
      _editing = arg;
      _name.text = arg.name;
      _servings.text = '${arg.servings}';
      _ingredients.addAll(arg.ingredients);
      _diets.addAll(arg.diets);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _servings.dispose();
    super.dispose();
  }

  int get _servingCount => int.tryParse(_servings.text) ?? 1;

  Recipe _draft() => Recipe(
        id: _editing?.id ?? 'draft',
        name: _name.text.trim(),
        servings: _servingCount < 1 ? 1 : _servingCount,
        ingredients: List.of(_ingredients),
        diets: {..._diets},
        isMine: true,
      );

  Future<double?> _askGrams(Food food) {
    final c = TextEditingController(text: '100');
    return showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(food.name),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: fieldDecoration('100', suffix: 'g'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final g = double.tryParse(c.text);
              Navigator.pop(ctx, (g != null && g > 0) ? g : null);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _addIngredient() async {
    final foods = context.read<AppState>().foods;
    final food = await showModalBottomSheet<Food>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.75,
          child: _FoodPicker(foods: foods),
        ),
      ),
    );
    if (food == null || !mounted) return;
    final grams = await _askGrams(food);
    if (grams == null || !mounted) return;
    setState(() => _ingredients.add(RecipeIngredient(food: food, grams: grams)));
  }

  void _save() {
    String? error;
    if (_name.text.trim().isEmpty) {
      error = 'Please enter a recipe name';
    } else if (_servingCount < 1) {
      error = 'Servings must be at least 1';
    } else if (_ingredients.isEmpty) {
      error = 'Add at least one ingredient';
    }
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final s = context.read<AppState>();
    final d = _draft();
    if (_editing != null) {
      s.updateRecipe(d);
    } else {
      s.addRecipe(Recipe(
        id: s.newRecipeId(),
        name: d.name,
        servings: d.servings,
        ingredients: d.ingredients,
        diets: d.diets,
        isMine: true,
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final d = _draft();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor(_editing != null ? 'Edit recipe' : 'New recipe'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          fieldLabel('Recipe name'),
          TextField(controller: _name, decoration: fieldDecoration('e.g. Mum\'s chicken congee')),
          fieldLabel('Servings this recipe makes'),
          TextField(
            controller: _servings,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: fieldDecoration('1'),
          ),
          fieldLabel('Dietary tags (optional)'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _dietOptions
                .map((o) => FilterChip(
                      label: Text(o),
                      selected: _diets.contains(o),
                      selectedColor: AppColors.chipBg,
                      onSelected: (v) => setState(() => v ? _diets.add(o) : _diets.remove(o)),
                    ))
                .toList(),
          ),
          fieldLabel('Ingredients'),
          for (var i = 0; i < _ingredients.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                          '${_ingredients[i].food.name} · ${_ingredients[i].grams.toStringAsFixed(0)} g',
                          style: const TextStyle(fontSize: 13)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                      onPressed: () => setState(() => _ingredients.removeAt(i)),
                    ),
                  ],
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _addIngredient,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              side: const BorderSide(color: AppColors.cardBorder),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.add, color: AppColors.green),
            label: const Text('Add ingredient', style: TextStyle(color: AppColors.green)),
          ),
          if (_ingredients.isNotEmpty) ...[
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nutrition per serving (calculated)',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Text(
                      '${d.kcal.toStringAsFixed(0)} kcal · ${d.protein.toStringAsFixed(1)} g protein · '
                      '${d.omega3.toStringAsFixed(2)} g omega-3 · ${d.omega6.toStringAsFixed(2)} g omega-6',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            style: primaryButtonStyle(),
            onPressed: _save,
            child: Text(_editing != null ? 'Save changes' : 'Save recipe',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _FoodPicker extends StatefulWidget {
  final List<Food> foods;
  const _FoodPicker({required this.foods});

  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = widget.foods
        .where((f) => f.name.toLowerCase().contains(_q.trim().toLowerCase()))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: TextField(
            onChanged: (v) => setState(() => _q = v),
            decoration: fieldDecoration('Search foods').copyWith(
              prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, i) => ListTile(
              title: Text(list[i].name, style: const TextStyle(fontSize: 14)),
              subtitle: Text('${list[i].kcal.toStringAsFixed(0)} kcal per 100 g',
                  style: const TextStyle(fontSize: 12)),
              onTap: () => Navigator.pop(context, list[i]),
            ),
          ),
        ),
      ],
    );
  }
}
