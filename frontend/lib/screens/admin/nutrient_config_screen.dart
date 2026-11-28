import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_nutrients_service.dart';
import '../../theme.dart';

/// US#18, stage 1: display the CURRENT backend capabilities, not sample data.
/// Adding/editing the globally tracked nutrient set needs a schema migration,
/// food-log snapshots, reports, and UI integration. It is not silently faked.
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
      if (!mounted) return;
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

  Future<void> _openDetails(AdminSupportedNutrient nutrient) async {
    await Navigator.pushNamed(
      context,
      '/nutrient-edit',
      arguments: nutrient.toRouteArgument(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tracked = _nutrients.where((n) => n.scope != 'Food catalogue only').toList();
    final catalogueOnly = _nutrients.where((n) => n.scope == 'Food catalogue only').toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text(
          'Supported Nutrients',
          style: TextStyle(
            color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Adding a tracked nutrient requires backend and database changes',
            onPressed: null,
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: 'Refresh supported nutrients',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh, color: AppColors.green),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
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
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      Text('${tracked.length} NUTRIENTS USED IN LOGGING/GOALS',
                          style: AppTextStyles.label),
                      const SizedBox(height: 10),
                      for (final nutrient in tracked) ...[
                        _nutrientCard(nutrient),
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 14),
                      Text('${catalogueOnly.length} FOOD CATALOGUE NUTRIENTS',
                          style: AppTextStyles.label),
                      const SizedBox(height: 10),
                      for (final nutrient in catalogueOnly) ...[
                        _nutrientCard(nutrient),
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.cardAltBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'These values reflect what the backend currently supports. '
                          'Adding, renaming or hiding nutrients app-wide is not yet '
                          'available: it requires coordinated database, logging, '
                          'reporting and user-interface updates. No existing data '
                          'has been modified.',
                          style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary, height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _nutrientCard(AdminSupportedNutrient nutrient) {
    return Container(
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
                Text(
                  'Unit: ${nutrient.unit} · '
                  '${nutrient.required ? 'Required' : 'Optional (nullable)'}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(nutrient.scope,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _openDetails(nutrient),
            child: const Text(
              'Details',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                  color: AppColors.green),
            ),
          ),
        ],
      ),
    );
  }
}
