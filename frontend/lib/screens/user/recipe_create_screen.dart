import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// US#61 — create a recipe not available in the app's recipe database.
/// US#62 — add ingredients and quantities, so nutrition info is calculated
///         automatically.
/// US#63 — edit a saved recipe.
///
/// One screen serves both Create and Edit (same lesson learned from the
/// Admin suspend-profile fix: Edit must open pre-filled, not blank).
/// Pass [isEdit] true to open pre-filled with the recipe's existing values
/// and show "Edit recipe" as the title; omit it (or pass false) for a
/// blank "New recipe" form. When isEdit is true, the [Recipe] being edited
/// must be passed as the route argument (recipe_detail_screen does this).
class RecipeCreateScreen extends StatefulWidget {
  final bool isEdit;
  const RecipeCreateScreen({super.key, this.isEdit = false});

  @override
  State<RecipeCreateScreen> createState() => _RecipeCreateScreenState();
}

class _RecipeCreateScreenState extends State<RecipeCreateScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _timeController;
  late final TextEditingController _stepsController;
  late final List<TextEditingController> _ingredientControllers;
  Recipe? _editingRecipe;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    if (widget.isEdit) {
      final recipe = ModalRoute.of(context)?.settings.arguments as Recipe?;
      _editingRecipe = recipe;
      _nameController = TextEditingController(text: recipe?.name ?? '');
      _timeController = TextEditingController(
        text: recipe?.prepTime.replaceAll(RegExp(r'[^0-9]'), '') ?? '',
      );
      _ingredientControllers = (recipe?.ingredients ?? const ['', ''])
          .map((i) => TextEditingController(text: i))
          .toList();
      _stepsController = TextEditingController(text: recipe?.steps.join('\n') ?? '');
    } else {
      _nameController = TextEditingController();
      _timeController = TextEditingController();
      _ingredientControllers = [TextEditingController(), TextEditingController()];
      _stepsController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _timeController.dispose();
    _stepsController.dispose();
    for (final c in _ingredientControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addIngredientField() {
    setState(() => _ingredientControllers.add(TextEditingController()));
  }

  void _handleSave() {
    // TODO: call backend to create/update the recipe, e.g.:
    //   final ingredients = _ingredientControllers.map((c) => c.text).where((t) => t.isNotEmpty).toList();
    //   if (widget.isEdit) {
    //     await ApiService.updateRecipe(_editingRecipe!.id, name: _nameController.text, ingredients: ingredients, ...);
    //   } else {
    //     await ApiService.createRecipe(name: _nameController.text, ingredients: ingredients, ...);
    //   }
    // Calories, protein, omega-3 and omega-6 are calculated by the backend
    // from the ingredients provided (US#62).
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(widget.isEdit ? 'Edit recipe' : 'New recipe',
            style: const TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 16)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                children: [
                  _label('Recipe name'),
                  const SizedBox(height: 6),
                  _input(_nameController, 'e.g. Baked salmon with greens'),
                  const SizedBox(height: 14),

                  _label('Prep time (minutes)'),
                  const SizedBox(height: 6),
                  _input(_timeController, '25', keyboardType: TextInputType.number),
                  const SizedBox(height: 14),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _label('Ingredients'),
                      TextButton(
                        onPressed: _addIngredientField,
                        child: const Text('+ Add ingredient', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ...List.generate(_ingredientControllers.length, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _input(_ingredientControllers[i], 'e.g. 1 salmon fillet (180g)'),
                    );
                  }),
                  const SizedBox(height: 10),

                  _label('Steps'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _stepsController,
                    maxLines: 5,
                    decoration: InputDecoration(
                      hintText: '1. Preheat oven to 200°C.\n2. Season salmon and bake for 15 minutes.',
                      filled: true, fillColor: Colors.white,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.cardBorder)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Calories, protein, omega-3 and omega-6 are calculated automatically from the ingredients you add.',
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.5),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 22),
              child: SizedBox(
                height: 48,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(widget.isEdit ? 'Save changes' : 'Save recipe', style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600));

  Widget _input(TextEditingController controller, String hint, {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.cardBorder)),
      ),
    );
  }
}
