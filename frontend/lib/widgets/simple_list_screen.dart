import 'package:flutter/material.dart';
import '../theme.dart';
import 'admin_bottom_nav.dart';

/// A reusable list-screen layout used by User Profiles and User Accounts
/// (US#4/#7, #9/#12). Includes a search field that filters rows by title
/// or subtitle as the admin types (satisfies US#7 "search user profiles"
/// and US#12 "search user accounts").
class SimpleListScreen extends StatefulWidget {
  final String title;
  final int bottomNavIndex;
  final List<ListRowData> rows;
  final VoidCallback? onAdd;
  final String searchHint;

  const SimpleListScreen({
    super.key,
    required this.title,
    required this.bottomNavIndex,
    required this.rows,
    this.onAdd,
    this.searchHint = 'Search',
  });

  @override
  State<SimpleListScreen> createState() => _SimpleListScreenState();
}

class _SimpleListScreenState extends State<SimpleListScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final rows = q.isEmpty
        ? widget.rows
        : widget.rows
            .where((r) => r.title.toLowerCase().contains(q) || r.subtitle.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(widget.title, style: const TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
        actions: widget.onAdd == null ? null : [
          IconButton(icon: const Icon(Icons.add, color: AppColors.textPrimary), onPressed: widget.onAdd),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: widget.searchHint,
                prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textMuted),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.cardBorder)),
              ),
            ),
          ),
          if (rows.isEmpty)
            Expanded(
              child: Center(
                child: Text('No results for "${_query.trim()}"', style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ),
            )
          else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final row = rows[i];
                return InkWell(
                  onTap: row.onTap,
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
                              Text(row.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              const SizedBox(height: 2),
                              Text(row.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        if (row.badge != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: row.badgeColor?.withValues(alpha: 0.12) ?? AppColors.chipBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(row.badge!, style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600,
                              color: row.badgeColor ?? AppColors.textSecondary,
                            )),
                          ),
                        const SizedBox(width: 6),
                        const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          AdminBottomNav(currentIndex: widget.bottomNavIndex),
        ],
      ),
    );
  }
}

class ListRowData {
  final String title;
  final String subtitle;
  final String? badge;
  final Color? badgeColor;
  final VoidCallback? onTap;

  ListRowData({
    required this.title,
    required this.subtitle,
    this.badge,
    this.badgeColor,
    this.onTap,
  });
}
