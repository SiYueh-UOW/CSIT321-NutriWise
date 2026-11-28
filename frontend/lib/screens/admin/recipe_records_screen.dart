import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_recipe_records_service.dart';
import '../../theme.dart';
import '../../widgets/admin_bottom_nav.dart';

/// US#14 — Recipe Records backed by the real MySQL recipes catalogue.
/// The existing Records tabs, search, cards and bottom navigation are retained.
class RecipeRecordsScreen extends StatefulWidget {
  const RecipeRecordsScreen({super.key});

  @override
  State<RecipeRecordsScreen> createState() => _RecipeRecordsScreenState();
}

class _RecipeRecordsScreenState extends State<RecipeRecordsScreen> {
  static const _pageSize = 50;
  final _service = AdminRecipeRecordsService();
  final _search = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;
  List<AdminRecipeRecord> _records = [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  int? _deletingId;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
  }

  @override
  void dispose() {
    _requestId++;
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reload);
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final requestId = ++_requestId;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in using an administrator account.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
    });
    try {
      final page = await _service.getRecipes(
        token, query: _search.text, limit: _pageSize,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _records = page.items;
        _total = page.total;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _records.length >= _total) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;
    final requestId = _requestId;
    setState(() => _loadingMore = true);
    try {
      final page = await _service.getRecipes(
        token,
        query: _search.text,
        limit: _pageSize,
        offset: _records.length,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _records = [..._records, ...page.items];
        _total = page.total;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not load more recipes: $error'),
      ));
    }
  }

  Future<void> _edit(AdminRecipeRecord record) async {
    await Navigator.pushNamed(
      context,
      '/recipe-record-edit',
      arguments: record.toRouteArgument(),
    );
    if (mounted) await _reload();
  }

  Future<void> _remove(AdminRecipeRecord record) async {
    bool matches = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Remove this recipe?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('"${record.name}" will be permanently removed from the '
                  'recipe catalogue, including all of its ingredient links '
                  'and users\' saved favourites. This cannot be undone.'),
              const SizedBox(height: 12),
              const Text('Type the recipe name to confirm:',
                  style: TextStyle(fontSize: 12)),
              const SizedBox(height: 6),
              TextField(
                onChanged: (text) => updateDialog(() =>
                    matches = text.trim() == record.name),
                decoration: const InputDecoration(
                  hintText: 'Exact recipe name',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: matches ? () => Navigator.pop(dialogContext, true) : null,
              child: const Text('Remove', style: TextStyle(
                color: AppColors.orange, fontWeight: FontWeight.w600,
              )),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;
    setState(() => _deletingId = record.id);
    try {
      await _service.deleteRecipe(token, record.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recipe record removed.')),
      );
      await _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.toString().replaceFirst('Exception: ', '')),
      ));
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: 1,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: const Text('Records', style: TextStyle(
            color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18,
          )),
          bottom: TabBar(
            labelColor: AppColors.green,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.green,
            tabs: const [Tab(text: 'Food'), Tab(text: 'Recipe')],
            onTap: (index) {
              if (index == 0) {
                Navigator.pushReplacementNamed(context, '/food-records');
              }
            },
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                children: [
                  TextField(
                    controller: _search,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search recipe records',
                      prefixIcon: const Icon(Icons.search, size: 20,
                          color: AppColors.textMuted),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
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
                  Text(
                    'Correct recipe descriptions and instructions, or remove '
                    'incorrect recipes. $_total record(s) match. '
                    'Allergen review is shown separately from moderation.',
                    style: const TextStyle(fontSize: 12,
                        color: AppColors.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _loading ? null : _reload,
                      icon: const Icon(Icons.refresh, size: 17),
                      label: const Text('Refresh'),
                    ),
                  ),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 35),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: AppColors.orange)),
                    TextButton(onPressed: _reload, child: const Text('Try again')),
                  ] else if (_records.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(child: Text(
                        _search.text.trim().isEmpty
                            ? 'No recipe records found.'
                            : 'No results for "${_search.text.trim()}"',
                        style: const TextStyle(fontSize: 13,
                            color: AppColors.textMuted),
                      )),
                    )
                  else ...[
                    for (final record in _records) ...[
                      _recordCard(record),
                      const SizedBox(height: 10),
                    ],
                    if (_records.length < _total)
                      Center(child: TextButton(
                        onPressed: _loadingMore ? null : _loadMore,
                        child: Text(_loadingMore
                            ? 'Loading...' : 'Load more ($_total total)'),
                      )),
                  ],
                ],
              ),
            ),
            const AdminBottomNav(currentIndex: 3),
          ],
        ),
      ),
    );
  }

  Widget _recordCard(AdminRecipeRecord record) {
    final allergenVerified = record.allergenReviewStatus == 'VERIFIED';
    final deleting = _deletingId == record.id;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(record.name,
                style: const TextStyle(fontWeight: FontWeight.w600,
                    fontSize: 14))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (allergenVerified ? AppColors.green : AppColors.orange)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                allergenVerified ? 'Allergens: Verified' : 'Allergens: Unverified',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                    color: allergenVerified ? AppColors.green : AppColors.orange),
              ),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            record.source == 'USER'
                ? '${record.sourceLabel} · ${record.ownerLabel}'
                : record.sourceLabel,
            style: const TextStyle(fontSize: 12,
                color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(record.nutrientSummary,
              style: const TextStyle(fontSize: 12,
                  color: AppColors.textSecondary)),
          if (record.ingredients.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(record.ingredientSummary, maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11,
                    color: AppColors.textMuted)),
          ],
          const SizedBox(height: 8),
          Row(children: [
            InkWell(
              onTap: deleting ? null : () => _edit(record),
              child: const Text('Edit', style: TextStyle(fontSize: 12,
                  fontWeight: FontWeight.w600, color: AppColors.green)),
            ),
            const SizedBox(width: 16),
            InkWell(
              onTap: deleting ? null : () => _remove(record),
              child: Text(deleting ? 'Removing...' : 'Remove',
                  style: const TextStyle(fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.orange)),
            ),
          ]),
        ],
      ),
    );
  }
}
