import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_food_nutrients_service.dart';
import '../../theme.dart';
import '../../widgets/app_message.dart';

/// US#18 phase 2B.1: store custom nutrient values per food's default serving.
/// Food logs and reports will be connected in the next stage.
class AdminFoodCustomNutrientsScreen extends StatefulWidget {
  final int foodId;

  const AdminFoodCustomNutrientsScreen({super.key, required this.foodId});

  @override
  State<AdminFoodCustomNutrientsScreen> createState() =>
      _AdminFoodCustomNutrientsScreenState();
}

class _AdminFoodCustomNutrientsScreenState
    extends State<AdminFoodCustomNutrientsScreen> {
  final _service = AdminFoodNutrientsService();
  final Map<int, TextEditingController> _inputs = {};
  AdminFoodCustomNutrients? _food;
  bool _initialised = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialised) {
      _initialised = true;
      _load();
    }
  }

  Future<void> _load() async {
    final token = context.read<AuthState>().accessToken;
    setState(() {
      _loading = true;
      _error = null;
    });
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in as an administrator.';
      });
      return;
    }
    try {
      final food = await _service.getFood(token, widget.foodId);
      if (!mounted) return;
      for (final c in _inputs.values) {
        c.dispose();
      }
      _inputs.clear();
      for (final n in food.nutrients.where((n) => n.isActive)) {
        _inputs[n.nutrientId] = TextEditingController(
          text: n.amount == null ? '' : _format(n.amount!),
        );
      }
      setState(() {
        _food = food;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _format(double value) => value.toStringAsFixed(4)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');

  Future<void> _save() async {
    if (_saving || _food == null) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() => _error = 'Please log in as an administrator.');
      return;
    }

    final values = <int, double?>{};
    for (final nutrient in _food!.nutrients.where((n) => n.isActive)) {
      final raw = _inputs[nutrient.nutrientId]!.text.trim();
      if (raw.isEmpty) {
        values[nutrient.nutrientId] = null;
        continue;
      }
      final amount = double.tryParse(raw);
      if (!RegExp(r'^\d+(?:\.\d{1,4})?$').hasMatch(raw) ||
          amount == null || !amount.isFinite ||
          amount < 0 || amount >= 100000000) {
        setState(() => _error =
            '${nutrient.name}: enter a non-negative number (up to 4 decimals), or leave blank.');
        return;
      }
      values[nutrient.nutrientId] = amount;
    }
    if (values.isEmpty) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.saveFood(token, widget.foodId, values);
      if (!mounted) return;
      showSuccessMessage(context, 'Nutrient values saved.');
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final c in _inputs.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final food = _food;
    final active = food?.nutrients.where((n) => n.isActive).toList() ?? [];
    final inactive = food?.nutrients.where((n) => !n.isActive).toList() ?? [];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Custom nutrients', style: TextStyle(
            color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
        actions: [
          IconButton(
            tooltip: 'Reload nutrient values',
            onPressed: _loading || _saving ? null : _load,
            icon: const Icon(Icons.refresh, color: AppColors.green),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : food == null
              ? Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error ?? 'Food not found.'),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ))
              : Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: ListView(children: [
                        Text(food.foodName, style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600,
                        )),
                        const SizedBox(height: 4),
                        Text('Values per ${_format(food.servingSize)} ${food.servingUnit}',
                            style: AppTextStyles.label),
                        const SizedBox(height: 18),
                        if (active.isEmpty)
                          const Text('No active custom nutrient definitions. '
                            'Add one under Admin → Supported Nutrients.',
                            style: TextStyle(color: AppColors.textSecondary)),
                        for (final nutrient in active) ...[
                          Text('${nutrient.name} (${nutrient.unit})',
                              style: const TextStyle(fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _inputs[nutrient.nutrientId],
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: InputDecoration(
                              hintText: 'Not provided (leave blank)',
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: AppColors.cardBorder),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        if (inactive.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('DISABLED DEFINITIONS — READ ONLY',
                              style: AppTextStyles.label),
                          const SizedBox(height: 8),
                          for (final nutrient in inactive)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                '${nutrient.name}: ${nutrient.amount == null ? 'Not provided' : '${_format(nutrient.amount!)} ${nutrient.unit}'}',
                                style: const TextStyle(fontSize: 12,
                                    color: AppColors.textSecondary),
                              ),
                            ),
                        ],
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.cardAltBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'Blank means unknown, not zero. This changes the food catalogue only; '
                            'historical food logs stay unchanged. Logging and reports will support '
                            'these custom nutrients in the next stage.',
                            style: TextStyle(fontSize: 12,
                              color: AppColors.textSecondary, height: 1.5),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Text(_error!, style: const TextStyle(
                              color: AppColors.orange, fontSize: 12)),
                        ],
                      ])),
                      if (active.isNotEmpty)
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
                            child: Text(_saving ? 'Saving...' : 'Save custom nutrients',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}
