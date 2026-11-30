import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_recipe_records_service.dart';
import '../../theme.dart';
import '../../widgets/app_message.dart';

/// US#14 — Edit real recipe metadata; preserves ingredients and nutrient totals.
/// Linked-food ingredient correction requires a separate structured editor.
class RecipeRecordEditScreen extends StatefulWidget {
  const RecipeRecordEditScreen({super.key});

  @override
  State<RecipeRecordEditScreen> createState() => _RecipeRecordEditScreenState();
}

class _RecipeRecordEditScreenState extends State<RecipeRecordEditScreen> {
  final _service = AdminRecipeRecordsService();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _instructionsController = TextEditingController();
  final _servingsController = TextEditingController();
  AdminRecipeRecord? _record;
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
    final id = argument is RecipeRecord ? int.tryParse(argument.id) : null;
    if (id == null) {
      setState(() {
        _loading = false;
        _error = 'Recipe ID is missing or invalid.';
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
        _error = 'Please log in with an administrator account.';
      });
      return;
    }
    try {
      final record = await _service.getRecipe(token, id);
      if (!mounted) return;
      _nameController.text = record.name;
      _descriptionController.text = record.description;
      _instructionsController.text = record.instructions;
      _servingsController.text = '${record.servings}';
      setState(() {
        _record = record;
        _loading = false;
        _error = null;
      });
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
    _nameController.dispose();
    _descriptionController.dispose();
    _instructionsController.dispose();
    _servingsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _record == null) return;
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final instructions = _instructionsController.text.trim();
    final servings = int.tryParse(_servingsController.text.trim());
    if (name.isEmpty || name.length > 255) {
      setState(() => _error = 'Recipe name must be 1–255 characters.');
      return;
    }
    if (description.length > 5000 || instructions.length > 16000) {
      setState(() => _error = 'Recipe description or instructions are too long.');
      return;
    }
    if (servings == null || servings < 1 || servings > 100) {
      setState(() => _error = 'Servings must be between 1 and 100.');
      return;
    }
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Please log in with an administrator account.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.updateRecipe(token,
        id: _record!.id,
        name: name,
        description: description,
        instructions: instructions,
        servings: servings,
      );
      if (!mounted) return;
      showSuccessMessage(context, 'Recipe record updated.');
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Edit Recipe Record', style: TextStyle(
          color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18,
        )),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _record == null
              ? Center(child: Text(_error ?? 'Recipe not found.'))
              : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Expanded(child: ListView(children: [
                    _label('Recipe name'),
                    _textField(_nameController, 'Recipe name'),
                    const SizedBox(height: 14),
                    _label('Ingredients (linked foods — read-only)'),
                    _readOnlyValue(_record!.ingredientSummary),
                    const SizedBox(height: 6),
                    const Text(
                      'Ingredients reference food IDs and serving units. '
                      'They cannot be edited as plain text without invalidating '
                      'calorie, protein, omega-3 and omega-6 calculations.',
                      style: TextStyle(fontSize: 11,
                          color: AppColors.textMuted, height: 1.5),
                    ),
                    const SizedBox(height: 14),
                    _label('Description'),
                    _textField(_descriptionController,
                        'Description (optional)', maxLines: 3),
                    const SizedBox(height: 14),
                    _label('Instructions'),
                    _textField(_instructionsController,
                        'Cooking instructions', maxLines: 4),
                    const SizedBox(height: 14),
                    _label('Servings'),
                    _textField(_servingsController, 'Servings',
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 14),
                    _label('Submitted by'),
                    _readOnlyValue(_record!.ownerLabel),
                    const SizedBox(height: 14),
                    _label('Allergen review status (read-only)'),
                    _readOnlyValue(_record!.allergenReviewStatus),
                    const SizedBox(height: 10),
                    const Text(
                      'Allergen verification is NOT a general recipe approval '
                      'or "Flagged" status. This form does not approve allergens.',
                      style: TextStyle(fontSize: 11,
                          color: AppColors.textMuted, height: 1.5),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(
                        color: AppColors.orange, fontSize: 12,
                      )),
                    ],
                  ])),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(_saving ? 'Saving...' : 'Save changes',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: const TextStyle(
      fontSize: 13, fontWeight: FontWeight.w600,
    )),
  );

  Widget _textField(TextEditingController controller, String hint,
      {int maxLines = 1, TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14,
            vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
    );
  }

  Widget _readOnlyValue(String value) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(
      color: AppColors.cardAltBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.cardBorder),
    ),
    child: Text(value, style: const TextStyle(fontSize: 14,
        color: AppColors.textMuted)),
  );
}
