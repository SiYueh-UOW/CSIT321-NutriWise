import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// Edit Food Record — reached by tapping "Edit" on a row in Food Records
/// (US#13). No new User Story needed; this is the same screen the
/// wireframe's Step 2 shows, just wired up.
class FoodRecordEditScreen extends StatefulWidget {
  const FoodRecordEditScreen({super.key});

  @override
  State<FoodRecordEditScreen> createState() => _FoodRecordEditScreenState();
}

class _FoodRecordEditScreenState extends State<FoodRecordEditScreen> {
  FoodRecord? _record;
  bool _initialized = false;
  late TextEditingController _nameController;
  late TextEditingController _kcalController;
  late TextEditingController _proteinController;
  String _status = 'Verified';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _record = ModalRoute.of(context)?.settings.arguments as FoodRecord?;
      _nameController = TextEditingController(text: _record?.name ?? '');
      _kcalController = TextEditingController(text: _record?.kcal ?? '');
      _proteinController = TextEditingController(text: _record?.protein ?? '');
      _status = _record?.status ?? 'Verified';
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _kcalController.dispose();
    _proteinController.dispose();
    super.dispose();
  }

  void _save() {
    // TODO: send the corrected values to the backend, e.g.:
    //   await ApiService.updateFoodRecord(_record!.id, name: ..., kcal: ..., protein: ..., status: ...);
    final updated = FoodRecord(
      id: _record?.id ?? '',
      name: _nameController.text,
      kcal: _kcalController.text,
      protein: _proteinController.text,
      source: _record?.source ?? 'User submitted',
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
        title: const Text('Edit Food Record', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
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
                    _label('Food name'),
                    _textField(_nameController, 'Food name'),
                    const SizedBox(height: 14),
                    _label('Calories (kcal)'),
                    _textField(_kcalController, 'Calories', keyboardType: TextInputType.number),
                    const SizedBox(height: 14),
                    _label('Protein (g)'),
                    _textField(_proteinController, 'Protein', keyboardType: TextInputType.number),
                    const SizedBox(height: 14),
                    _label('Source'),
                    // Source is read-only: it reflects where the record came from
                    // (Food API vs. user submitted) and isn't something admins edit.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.cardAltBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Text(
                        _record?.source ?? 'User submitted',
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
                      'Correcting these values updates every food log that references '
                      'this item, so nutrient totals stay accurate.',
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

  Widget _textField(TextEditingController controller, String hint, {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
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
