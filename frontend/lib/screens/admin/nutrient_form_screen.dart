import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// US#18 — Configure supported nutrients (the Add/Edit half of the flow;
/// the list lives in nutrient_config_screen.dart).
///
/// One screen serves both Add and Edit, same pattern as RecipeCreateScreen.
/// Pass [isEdit] true to open pre-filled with the nutrient's existing
/// values; omit it (or pass false) for a blank "Add nutrient" form. When
/// isEdit is true, the [Nutrient] being edited must be passed as the route
/// argument (nutrient_config_screen does this from its "Edit" button).
class NutrientFormScreen extends StatefulWidget {
  final bool isEdit;
  const NutrientFormScreen({super.key, this.isEdit = false});

  @override
  State<NutrientFormScreen> createState() => _NutrientFormScreenState();
}

class _NutrientFormScreenState extends State<NutrientFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _unitController;
  bool _required = true;
  Nutrient? _editingNutrient;
  bool _initialized = false;
  String? _nameError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    if (widget.isEdit) {
      final nutrient = ModalRoute.of(context)?.settings.arguments as Nutrient?;
      _editingNutrient = nutrient;
      _nameController = TextEditingController(text: nutrient?.name ?? '');
      _unitController = TextEditingController(text: nutrient?.unit ?? '');
      _required = nutrient?.required ?? true;
    } else {
      _nameController = TextEditingController();
      _unitController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _handleSave() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Required');
      return;
    }

    // TODO: call backend to create/update this nutrient, e.g.:
    //   if (widget.isEdit) {
    //     await ApiService.updateNutrient(_editingNutrient!.id,
    //         name: name, unit: _unitController.text, required: _required);
    //   } else {
    //     await ApiService.createNutrient(
    //         name: name, unit: _unitController.text, required: _required);
    //   }
    // Block on a duplicate name here (per the alt flow in US#18) with an
    // inline error on _nameController instead of popping, once the
    // backend can tell us the name already exists.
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
        title: Text(widget.isEdit ? 'Edit nutrient' : 'Add nutrient',
            style: const TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 17)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  children: [
                    _label('Nutrient name'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      onChanged: (_) {
                        if (_nameError != null) setState(() => _nameError = null);
                      },
                      decoration: InputDecoration(
                        hintText: 'e.g. Vitamin D',
                        errorText: _nameError,
                        filled: true, fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                      ),
                    ),
                    const SizedBox(height: 14),

                    _label('Unit'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _unitController,
                      decoration: InputDecoration(
                        hintText: 'e.g. mcg, g, ml',
                        filled: true, fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                      ),
                    ),
                    const SizedBox(height: 14),

                    _label('Required or optional'),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.cardBorder),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: _toggleOption('Required', true)),
                          Expanded(child: _toggleOption('Optional (nullable)', false)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Optional nutrients are treated as null in calculations when a food entry is missing this value, rather than failing.',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.5),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(widget.isEdit ? 'Save changes' : 'Add nutrient', style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600));

  Widget _toggleOption(String label, bool value) {
    final selected = _required == value;
    return GestureDetector(
      onTap: () => setState(() => _required = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.green : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.textSecondary,
        )),
      ),
    );
  }
}
