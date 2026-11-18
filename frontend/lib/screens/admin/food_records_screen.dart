import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';
import '../../widgets/admin_bottom_nav.dart';

/// US#13 — Manage Food Records (correct or remove outdated/incorrect
/// food database entries, so nutrient calculations stay accurate).
/// Shares a bottom-nav "Records" destination with Recipe Records (tabs).
class FoodRecordsScreen extends StatefulWidget {
  const FoodRecordsScreen({super.key});

  @override
  State<FoodRecordsScreen> createState() => _FoodRecordsScreenState();
}

class _FoodRecordsScreenState extends State<FoodRecordsScreen> {
  // TODO: replace with the real food-records list from the backend
  // (e.g. GET /admin/food-records).
  final List<FoodRecord> _records = [
    const FoodRecord(id: 'fr1', name: 'Chicken rice, 1 plate', kcal: '620', protein: '28', source: 'Food API', status: 'Verified'),
    const FoodRecord(id: 'fr2', name: 'Roti prata, 1 piece', kcal: '130', protein: '3', source: 'User submitted', status: 'Flagged'),
    const FoodRecord(id: 'fr3', name: 'Greek yogurt, plain, 100g', kcal: '59', protein: '10', source: 'Food API', status: 'Verified'),
    const FoodRecord(id: 'fr4', name: 'Teh tarik, 1 cup', kcal: '130', protein: '2', source: 'User submitted', status: 'Flagged'),
  ];

  String _query = '';

  List<FoodRecord> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _records;
    return _records.where((r) =>
        r.name.toLowerCase().contains(q) || r.source.toLowerCase().contains(q)).toList();
  }

  void _delete(FoodRecord record) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete this food record?'),
        content: Text('"${record.name}" will be permanently removed. This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              // TODO: call the backend to delete the record, e.g.
              //   await ApiService.deleteFoodRecord(record.id);
              setState(() => _records.removeWhere((r) => r.id == record.id));
              Navigator.pop(dialogContext);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(FoodRecord record) async {
    final result = await Navigator.pushNamed(context, '/food-record-edit', arguments: record);
    if (result is FoodRecord && mounted) {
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
      initialIndex: 0,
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
              if (i == 1) Navigator.pushReplacementNamed(context, '/recipe-records');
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
                      hintText: 'Search food records',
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
                    'Correct or remove food records that are outdated or incorrect, so '
                    'nutrient calculations stay accurate. ${_records.where((r) => r.status == 'Flagged').length} of '
                    '8,512 are currently flagged.',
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

  Widget _recordCard(FoodRecord record) {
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
            '${record.kcal} kcal · ${record.protein}g protein · ${record.source}',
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
                onTap: () => _delete(record),
                child: const Text('Delete', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.orange)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
