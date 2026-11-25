import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// Edit Recipe Record — reached by tapping "Edit" on a row in Recipe
/// Records (US#14). Matches the wireframe's Step 2, now wired up.
class RecipeRecordEditScreen extends StatefulWidget {
  const RecipeRecordEditScreen({super.key});

  @override
  State<RecipeRecordEditScreen> createState() => _RecipeRecordEditScreenState();
}

class _RecipeRecordEditScreenState extends State<RecipeRecordEditScreen> {
  RecipeRecord? _record;
  bool _initialized = false;
  late TextEditingController _nameController;
  late TextEditingController _ingredientsController;
  String _status = 'Verified';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _record = ModalRoute.of(context)?.settings.arguments as RecipeRecord?;
      _nameController = TextEditingController(text: _record?.name ?? '');
      _ingredientsController = TextEditingController(text: _record?.ingredients ?? '');
      _status = _record?.status ?? 'Verified';
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ingredientsController.dispose();
    super.dispose();
  }

  void _save() {
    // TODO: send the corrected values to the backend, e.g.:
    //   await ApiService.updateRecipeRecord(_record!.id, name: ..., ingredients: ..., status: ...);
    final updated = RecipeRecord(
      id: _record?.id ?? '',
      name: _nameController.text,
      ingredients: _ingredientsController.text,
      submittedBy: _record?.submittedBy,
      submittedTimeText: _record?.submittedTimeText,
      status: _status,
    );
    Navigator.pop(context, updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Edit Recipe Record', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  children: [
                    _label('Recipe name'),
                    _textField(_nameController, 'Recipe name'),
                    const SizedBox(height: 14),
                    _label('Ingredients'),
                    _textField(_ingredientsController, 'Ingredients', maxLines: 3),
                    const SizedBox(height: 14),
                    _label('Submitted by'),
                    // Read-only: reflects where the recipe came from
                    // (Recipe API vs. the user who submitted it).
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.cardAltBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        _record?.submittedBy ?? 'Recipe API',
                        style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _label('Status'),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _status,
                          isExpanded: true,
                          icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textMuted),
                          style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                          items: const [
                            DropdownMenuItem(value: 'Verified', child: Text('Verified')),
                            DropdownMenuItem(value: 'Flagged', child: Text('Flagged')),
                          ],
                          onChanged: (v) => setState(() => _status = v ?? _status),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Use this to correct an inappropriate or incorrect '
                      'user-submitted recipe before approving it.',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.5),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Save changes', style: TextStyle(fontWeight: FontWeight.w600)),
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
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  Widget _textField(TextEditingController controller, String hint, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
      ),
    );
  }
}
