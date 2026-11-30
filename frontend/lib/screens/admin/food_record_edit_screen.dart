import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_food_records_service.dart';
import '../../theme.dart';
import '../../widgets/app_message.dart';

/// US#13 — Edit a real food catalogue record (not a local display-only copy).
class FoodRecordEditScreen extends StatefulWidget {
  const FoodRecordEditScreen({super.key});

  @override
  State<FoodRecordEditScreen> createState() => _FoodRecordEditScreenState();
}

class _FoodRecordEditScreenState extends State<FoodRecordEditScreen> {
  final _service = AdminFoodRecordsService();
  final _nameController = TextEditingController();
  final _kcalController = TextEditingController();
  final _proteinController = TextEditingController();
  final _omega3Controller = TextEditingController();
  final _omega6Controller = TextEditingController();
  AdminFoodRecord? _record;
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
    final id = argument is FoodRecord ? int.tryParse(argument.id) : null;
    if (id == null) {
      setState(() {
        _loading = false;
        _error = 'Food record ID is missing or invalid.';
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
        _error = 'Please log in as an administrator.';
      });
      return;
    }
    try {
      final food = await _service.getFood(token, id);
      if (!mounted) return;
      setState(() {
        _record = food;
        _loading = false;
        _error = null;
      });
      _nameController.text = food.name;
      _kcalController.text = AdminFoodRecord.displayNumber(food.caloriesKcal);
      _proteinController.text = AdminFoodRecord.displayNumber(food.proteinG, maxDecimals: 3);
      _omega3Controller.text = food.omega3G == null
          ? '' : AdminFoodRecord.displayNumber(food.omega3G!, maxDecimals: 3);
      _omega6Controller.text = food.omega6G == null
          ? '' : AdminFoodRecord.displayNumber(food.omega6G!, maxDecimals: 3);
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
    _kcalController.dispose();
    _proteinController.dispose();
    _omega3Controller.dispose();
    _omega6Controller.dispose();
    super.dispose();
  }

  double? _parseNonNegative(String text, String label,
      {bool optional = false, int decimals = 3}) {
    final trimmed = text.trim();
    if (optional && trimmed.isEmpty) return null;
    final value = double.tryParse(trimmed);
    if (value == null || !value.isFinite || value < 0) {
      throw FormatException('$label must be a non-negative number.');
    }
    final parts = trimmed.split('.');
    if (parts.length == 2 && parts[1].length > decimals) {
      throw FormatException('$label must have at most $decimals decimal places.');
    }
    if (value >= 10000000) {
      throw FormatException('$label is too large.');
    }
    return value;
  }

  Future<void> _save() async {
    if (_saving || _record == null) return;
    final name = _nameController.text.trim();
    if (name.isEmpty || name.length > 255) {
      setState(() => _error = 'Enter a food name (1–255 characters).');
      return;
    }
    double kcal;
    double protein;
    double? omega3;
    double? omega6;
    try {
      kcal = _parseNonNegative(_kcalController.text, 'Calories', decimals: 2)!;
      protein = _parseNonNegative(_proteinController.text, 'Protein')!;
      omega3 = _parseNonNegative(_omega3Controller.text, 'Omega-3', optional: true);
      omega6 = _parseNonNegative(_omega6Controller.text, 'Omega-6', optional: true);
    } on FormatException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Please log in as an administrator.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.updateFood(
        token, id: _record!.id, name: name, caloriesKcal: kcal,
        proteinG: protein, omega3G: omega3, omega6G: omega6,
      );
      if (!mounted) return;
      showSuccessMessage(context, 'Food record updated.');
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
        title: const Text('Edit Food Record', style: TextStyle(
          color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18,
        )),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _record == null
                  ? Center(child: Text(_error ?? 'Food record not found.'))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView(children: [
                            _label('Food name'),
                            _textField(_nameController, 'Food name'),
                            const SizedBox(height: 14),
                            _label('Calories (kcal)'),
                            _textField(_kcalController, 'Calories',
                                keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                            const SizedBox(height: 14),
                            _label('Protein (g)'),
                            _textField(_proteinController, 'Protein',
                                keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                            const SizedBox(height: 14),
                            _label('Omega-3 (g) — optional'),
                            _textField(_omega3Controller, 'Not provided',
                                keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                            const SizedBox(height: 14),
                            _label('Omega-6 (g) — optional'),
                            _textField(_omega6Controller, 'Not provided',
                                keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                            const SizedBox(height: 14),
                            _label('Source'),
                            _readOnlyValue(_record!.sourceLabel),
                            const SizedBox(height: 14),
                            _label('Serving size (nutrients above are per serving)'),
                            _readOnlyValue(
                              '${AdminFoodRecord.displayNumber(_record!.servingSize)} '
                              '${_record!.servingUnit}',
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Verification/flagging is not stored in the current food schema. '
                              'Changing catalogue nutrition affects future food logs; '
                              'existing saved logs keep their historical nutrient snapshots.',
                              style: TextStyle(fontSize: 11,
                                  color: AppColors.textMuted, height: 1.5),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Text(_error!, style: const TextStyle(
                                color: AppColors.orange, fontSize: 12,
                              )),
                            ],
                          ]),
                        ),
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
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _label(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  Widget _textField(TextEditingController controller, String hint,
      {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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

  Widget _readOnlyValue(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardAltBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Text(text, style: const TextStyle(
          fontSize: 14, color: AppColors.textMuted,
        )),
      );
}
