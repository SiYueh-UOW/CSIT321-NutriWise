import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_nutrients_service.dart';
import '../../theme.dart';
import '../../widgets/app_message.dart';

/// Add or edit custom nutrient definitions. Core nutrients stay read-only.
/// A custom definition does not yet affect live food logging/reporting.
class NutrientFormScreen extends StatefulWidget {
  final bool isEdit;
  const NutrientFormScreen({super.key, this.isEdit = false});

  @override
  State<NutrientFormScreen> createState() => _NutrientFormScreenState();
}

class _NutrientFormScreenState extends State<NutrientFormScreen> {
  final _service = AdminNutrientsService();
  final _name = TextEditingController();
  String _unit = 'mg';
  bool _isActive = true;
  bool _initialized = false;
  bool _saving = false;
  String? _error;
  AdminSupportedNutrient? _original;

  static const _units = ['g', 'mg', 'mcg', 'kcal', 'ml', 'IU'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final argument = ModalRoute.of(context)?.settings.arguments;
    if (argument is AdminSupportedNutrient) {
      _original = argument;
      _name.text = argument.name;
      _unit = _units.contains(argument.unit) ? argument.unit : 'g';
      _isActive = argument.active;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final trimmed = _name.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _error = 'Enter a nutrient name.');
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
      if (_original == null) {
        await _service.create(token, name: trimmed, unit: _unit);
        if (!mounted) return;
        showSuccessMessage(context, 'Nutrient added.');
      } else {
        final id = _original!.customId;
        if (id == null) throw Exception('Only custom definitions can be edited.');
        await _service.update(token, id, name: trimmed, isActive: _isActive);
        if (!mounted) return;
        showSuccessMessage(context, 'Nutrient updated.');
      }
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
    final coreDetails = widget.isEdit && (_original == null || !_original!.configurable);
    final editingCustom = widget.isEdit && _original?.configurable == true;
    final title = coreDetails ? 'Nutrient details'
        : editingCustom ? 'Configure nutrient' : 'Add nutrient';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(title, style: const TextStyle(
          color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 17,
        )),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(children: [
                  _label('Nutrient name'),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _name,
                    readOnly: coreDetails,
                    maxLength: 100,
                    decoration: _decoration('e.g. Vitamin D'),
                  ),
                  const SizedBox(height: 10),
                  _label('Unit'),
                  const SizedBox(height: 6),
                  if (widget.isEdit)
                    _value(_original?.unit ?? _unit)
                  else
                    DropdownButtonFormField<String>(
                      initialValue: _unit,
                      decoration: _decoration(null),
                      items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                      onChanged: (value) {
                        if (value != null) setState(() => _unit = value);
                      },
                    ),
                  const SizedBox(height: 14),
                  _label('Value requirement'),
                  const SizedBox(height: 6),
                  _value((_original?.required ?? false) ? 'Required' : 'Optional (nullable)'),
                  if (editingCustom) ...[
                    const SizedBox(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Definition enabled', style: TextStyle(fontSize: 13)),
                      subtitle: const Text('Disabling keeps historical data; it does not delete it.',
                          style: TextStyle(fontSize: 11)),
                      value: _isActive,
                      onChanged: _saving ? null : (value) => setState(() => _isActive = value),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cardAltBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      coreDetails
                        ? 'Built-in nutrients are defined by existing database columns and cannot be changed from this page.'
                        : 'This definition is saved in MySQL. An administrator can enter its amount for each food '
                          'under Nutritional Info. Food logs, goals and reports do not yet use custom nutrients.',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                  ],
                ]),
              ),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _saving ? null : (coreDetails ? () => Navigator.pop(context) : _save),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_saving ? 'Saving...' : coreDetails ? 'Back' : 'Save definition',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
    text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );

  Widget _value(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.cardBorder),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, style: const TextStyle(fontSize: 13)),
  );

  InputDecoration _decoration(String? hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.cardBorder),
    ),
  );
}
