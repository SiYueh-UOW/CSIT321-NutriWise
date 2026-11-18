import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';
import '../../widgets/admin_bottom_nav.dart';

/// US#14 — Manage Recipe Records (update or remove recipes that are
/// inappropriate or incorrect, including ones users submitted).
/// Same tabbed "Records" destination as Food Records (US#13).
class RecipeRecordsScreen extends StatefulWidget {
  const RecipeRecordsScreen({super.key});

  @override
  State<RecipeRecordsScreen> createState() => _RecipeRecordsScreenState();
}

class _RecipeRecordsScreenState extends State<RecipeRecordsScreen> {
  // TODO: replace with the real recipe-records list from the backend
  // (e.g. GET /admin/recipe-records).
  final List<RecipeRecord> _records = [
    const RecipeRecord(
      id: 'rr1', name: 'Baked salmon with greens',
      ingredients: '1 salmon fillet, 2 cups mixed greens, 1 tbsp olive oil, 1/2 lemon',
      status: 'Verified',
    ),
    const RecipeRecord(
      id: 'rr2', name: 'Keto beef bowl',
      ingredients: '200g beef strips, 1 cup cauliflower rice, 1/2 avocado, 1 tbsp olive oil',
      submittedBy: 'Daniel Ong', submittedTimeText: '2 days ago', status: 'Flagged',
    ),
    const RecipeRecord(
      id: 'rr3', name: 'Walnut & spinach salad',
      ingredients: '2 cups spinach, 1/4 cup walnuts, 1/2 apple, 1 tbsp balsamic vinaigrette',
      status: 'Verified',
    ),
    const RecipeRecord(
      id: 'rr4', name: '"Miracle" detox soup',
      ingredients: '1 cup cabbage, 1 cup celery, 1 onion, 1 can tomatoes, unverified "detox" herbs',
      submittedBy: 'Kumar Selvam', submittedTimeText: '5 days ago', status: 'Flagged',
    ),
  ];

  String _query = '';

  List<RecipeRecord> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _records;
    return _records.where((r) =>
        r.name.toLowerCase().contains(q) ||
        r.ingredients.toLowerCase().contains(q) ||
        (r.submittedBy?.toLowerCase().contains(q) ?? false)).toList();
  }

  void _remove(RecipeRecord record) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove this recipe?'),
        content: Text('"${record.name}" will be permanently removed. This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              // TODO: call the backend to remove the recipe, e.g.
              //   await ApiService.removeRecipeRecord(record.id);
              setState(() => _records.removeWhere((r) => r.id == record.id));
              Navigator.pop(dialogContext);
            },
            child: const Text('Remove', style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(RecipeRecord record) async {
    final result = await Navigator.pushNamed(context, '/recipe-record-edit', arguments: record);
    if (result is RecipeRecord && mounted) {
      setState(() {
        final i = _records.indexWhere((r) => r.id == result.id);
        if (i != -1) _records[i] = result;
      });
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
          title: const Text('Records', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
          bottom: TabBar(
            labelColor: AppColors.green,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.green,
            tabs: const [
              Tab(text: 'Food'),
              Tab(text: 'Recipe'),
            ],
            onTap: (i) {
              if (i == 0) Navigator.pushReplacementNamed(context, '/food-records');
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
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search recipe records',
                      prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textMuted),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Update or remove recipes that are inappropriate or incorrect, '
                    'including ones users submitted. ${_records.where((r) => r.status == 'Flagged').length} of '
                    '642 are currently flagged.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  if (_filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Center(
                        child: Text('No results for "${_query.trim()}"', style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                      ),
                    )
                  else
                    for (final record in _filtered) ...[
                      _recordCard(record),
                      const SizedBox(height: 10),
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

  Widget _recordCard(RecipeRecord record) {
    final verified = record.status == 'Verified';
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
          Row(
            children: [
              Expanded(
                child: Text(record.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (verified ? AppColors.green : AppColors.orange).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  record.status,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: verified ? AppColors.green : AppColors.orange),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            record.fromApi ? 'Recipe API' : 'Submitted by ${record.submittedBy} · ${record.submittedTimeText}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              InkWell(
                onTap: () => _edit(record),
                child: const Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.green)),
              ),
              const SizedBox(width: 16),
              InkWell(
                onTap: () => _remove(record),
                child: const Text('Remove', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.orange)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
