import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_food_records_service.dart';
import '../../theme.dart';

/// US#17 — Search real foods and choose a record to update nutrition.
/// The list is backed by GET /admin/food-records, never sample records.
class NutritionManagementScreen extends StatefulWidget {
  const NutritionManagementScreen({super.key});

  @override
  State<NutritionManagementScreen> createState() =>
      _NutritionManagementScreenState();
}

class _NutritionManagementScreenState extends State<NutritionManagementScreen> {
  final _service = AdminFoodRecordsService();
  final _search = TextEditingController();
  final List<AdminFoodRecord> _records = [];
  Timer? _debounce;
  int _requestId = 0;
  int _total = 0;
  bool _initialized = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reload);
  }

  Future<void> _reload() async {
    final requestId = ++_requestId;
    final token = context.read<AuthState>().accessToken;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
    });
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _records.clear();
        _total = 0;
        _error = 'Please log in as an administrator.';
      });
      return;
    }
    try {
      final page = await _service.getFoods(
        token,
        query: _search.text.trim(),
        limit: 50,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _records
          ..clear()
          ..addAll(page.items);
        _total = page.total;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _records.clear();
        _total = 0;
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading || _records.length >= _total) return;
    final requestId = _requestId;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _service.getFoods(
        token,
        query: _search.text.trim(),
        limit: 50,
        offset: _records.length,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _records.addAll(page.items);
        _total = page.total;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loadingMore = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _edit(AdminFoodRecord record) async {
    // Keep the existing route and FoodEntry argument contract. The edit page
    // fetches the latest record by the *real* database ID before saving.
    final result = await Navigator.pushNamed(
      context,
      '/nutrition-edit',
      arguments: FoodEntry(
        id: record.id.toString(),
        name: record.name,
        calories: AdminFoodRecord.displayNumber(record.caloriesKcal),
        protein: AdminFoodRecord.displayNumber(record.proteinG, maxDecimals: 3),
        fat: record.fatG == null
            ? ''
            : AdminFoodRecord.displayNumber(record.fatG!, maxDecimals: 3),
        omega3: record.omega3G == null
            ? null
            : AdminFoodRecord.displayNumber(record.omega3G!, maxDecimals: 3),
        omega6: record.omega6G == null
            ? null
            : AdminFoodRecord.displayNumber(record.omega6G!, maxDecimals: 3),
      ),
    );
    if (mounted && result == true) await _reload();
  }

  String _value(double? value) => value == null
      ? 'Not provided'
      : '${AdminFoodRecord.displayNumber(value, maxDecimals: 3)}g';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text(
          'Nutritional Info',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontFamily: 'Fraunces',
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh nutritional information',
            icon: const Icon(Icons.refresh, color: AppColors.green),
            onPressed: _loading ? null : _reload,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search food entries',
                prefixIcon: const Icon(
                  Icons.search, size: 20, color: AppColors.textMuted,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Nutrients are shown per food\'s default serving. '
              'Omega-3 and omega-6 can be unavailable rather than zero.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _records.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 8),
                              TextButton(onPressed: _reload, child: const Text('Retry')),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: _records.length + 1,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            if (index == _records.length) {
                              if (_records.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 22),
                                  child: Text(
                                    _search.text.trim().isEmpty
                                        ? 'No food entries available.'
                                        : 'No results for "${_search.text.trim()}"',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13, color: AppColors.textMuted,
                                    ),
                                  ),
                                );
                              }
                              return Column(
                                children: [
                                  if (_error != null)
                                    Text(_error!, textAlign: TextAlign.center),
                                  if (_records.length < _total)
                                    TextButton(
                                      onPressed: _loadingMore ? null : _loadMore,
                                      child: Text(_loadingMore
                                          ? 'Loading...'
                                          : 'Load more (${_records.length} of $_total)'),
                                    ),
                                ],
                              );
                            }
                            final entry = _records[index];
                            return InkWell(
                              onTap: () => _edit(entry),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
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
                                          Text(entry.name, style: const TextStyle(
                                            fontSize: 13, fontWeight: FontWeight.w600,
                                          )),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${AdminFoodRecord.displayNumber(entry.caloriesKcal)} kcal · '
                                            '${_value(entry.proteinG)} protein · '
                                            '${AdminFoodRecord.displayNumber(entry.servingSize)} ${entry.servingUnit}',
                                            style: const TextStyle(
                                              fontSize: 11, color: AppColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Omega-3: ${_value(entry.omega3G)} · '
                                            'Omega-6: ${_value(entry.omega6G)}',
                                            style: const TextStyle(
                                              fontSize: 11, color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right,
                                      size: 18,
                                      color: AppColors.textMuted,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
