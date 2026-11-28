import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_nutrients_service.dart';
import '../../theme.dart';

/// US#18 phase 2A: core nutrients remain fixed; custom definitions can be
/// created or disabled, but are not yet included in nutrition calculations.
class NutrientConfigScreen extends StatefulWidget {
  const NutrientConfigScreen({super.key});

  @override
  State<NutrientConfigScreen> createState() => _NutrientConfigScreenState();
}

class _NutrientConfigScreenState extends State<NutrientConfigScreen> {
  final _service = AdminNutrientsService();
  List<AdminSupportedNutrient> _nutrients = const [];
  bool _loading = true;
  bool _initialized = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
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
      final records = await _service.getSupported(token);
      if (!mounted) return;
      setState(() {
        _nutrients = records;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _nutrients = const [];
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _openForm(AdminSupportedNutrient? nutrient) async {
    final route = nutrient == null ? '/nutrient-add' : '/nutrient-edit';
    final result = await Navigator.pushNamed(
      context,
      route,
      arguments: nutrient,
    );
    if (result == true && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tracked = _nutrients.where((n) =>
        n.scope == 'Food logs and goals' || n.scope == 'Water logs and goals').toList();
    final catalogueOnly = _nutrients.where((n) => n.scope == 'Food catalogue only').toList();
    final custom = _nutrients.where((n) => n.isCustom).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Supported Nutrients', style: TextStyle(
          color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18,
        )),
        actions: [
          IconButton(
            tooltip: 'Create a custom nutrient definition',
            onPressed: _loading ? null : () => _openForm(null),
            icon: const Icon(Icons.add, color: AppColors.textPrimary),
          ),
          IconButton(
            tooltip: 'Refresh supported nutrients',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh, color: AppColors.green),
          ),
        ],
      ),
      body: _loading ? const Center(child: CircularProgressIndicator())
        : _error != null ? Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(onPressed: _load, child: const Text('Retry')),
              ],
            ),
          ),
        ) : RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [
              Text('${tracked.length} NUTRIENTS USED IN LOGGING/GOALS', style: AppTextStyles.label),
              const SizedBox(height: 10),
              for (final n in tracked) ...[_card(n), const SizedBox(height: 10)],
              const SizedBox(height: 14),
              Text('${catalogueOnly.length} FOOD CATALOGUE NUTRIENTS', style: AppTextStyles.label),
              const SizedBox(height: 10),
              for (final n in catalogueOnly) ...[_card(n), const SizedBox(height: 10)],
              const SizedBox(height: 14),
              Text('${custom.length} CUSTOM DEFINITIONS', style: AppTextStyles.label),
              const SizedBox(height: 10),
              for (final n in custom) ...[_card(n), const SizedBox(height: 10)],
              if (custom.isEmpty) const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Text('No custom nutrient definitions added.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.cardAltBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Custom nutrient definitions and per-food amounts are now saved in MySQL. '
                  'Food-log snapshots, daily summaries and reports do not yet include custom nutrients. '
                  'Disabling a definition retains previously saved amounts.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5),
                ),
              ),
            ],
          ),
        ),
    );
  }

  Widget _card(AdminSupportedNutrient nutrient) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.cardBorder),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nutrient.name,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text('Unit: ${nutrient.unit} · ${nutrient.required ? 'Required' : 'Optional (nullable)'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 2),
              Text(nutrient.isCustom
                ? (nutrient.active ? 'Food catalogue values supported · Logs/reports pending' : 'Disabled · History retained')
                : nutrient.scope,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
        TextButton(
          onPressed: () => _openForm(nutrient),
          child: Text(nutrient.configurable ? 'Configure' : 'Details',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                  color: AppColors.green)),
        ),
      ],
    ),
  );
}
