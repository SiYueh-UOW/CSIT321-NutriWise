import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_system_activity_service.dart';
import '../../theme.dart';

/// US#16 — Read real audit events with search, pagination and retry.
/// Existing card appearance is kept; no fictional events are displayed.
class SystemActivityScreen extends StatefulWidget {
  const SystemActivityScreen({super.key});

  @override
  State<SystemActivityScreen> createState() => _SystemActivityScreenState();
}

class _SystemActivityScreenState extends State<SystemActivityScreen> {
  final _service = AdminSystemActivityService();
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  List<AdminSystemActivity> _events = [];
  String _query = '';
  String? _error;
  int _total = 0;
  int _generation = 0;
  bool _loading = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _generation++;
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _generation++; // Ignore any response for the previous search text.
    _searchDebounce?.cancel();
    setState(() => _query = value);
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _load();
    });
  }

  Future<void> _load({bool append = false}) async {
    if (!mounted) return;
    if (append && (_loading || _loadingMore || _events.length >= _total)) {
      return;
    }

    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = 'Please sign in with an administrator account.';
      });
      return;
    }

    final requestId = ++_generation;
    final offset = append ? _events.length : 0;
    setState(() {
      if (append) {
        _loadingMore = true;
      } else {
        _loading = true;
      }
      _error = null;
    });

    try {
      final page = await _service.getActivities(
        token,
        query: _query,
        limit: 30,
        offset: offset,
      );
      if (!mounted || requestId != _generation) return;
      setState(() {
        _events = append ? [..._events, ...page.items] : page.items;
        _total = page.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != _generation) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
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
        title: const Text(
          'System Activity',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontFamily: 'Fraunces',
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh activity',
            onPressed: _loading || _loadingMore ? null : () => _load(),
            icon: const Icon(Icons.refresh, color: AppColors.green),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Search system activity',
                prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textMuted),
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
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _events.isEmpty) {
      return _messageWithRetry(_error!);
    }
    if (_events.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _query.trim().isEmpty
                ? 'No system activity has been recorded yet. New administrative changes will appear here.'
                : 'No recorded activity matches "${_query.trim()}".',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      itemCount: _events.length + 1,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == _events.length) return _listFooter();
        return _activityCard(_events[index]);
      },
    );
  }

  Widget _listFooter() {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(_error!, textAlign: TextAlign.center),
            TextButton(onPressed: () => _load(append: true), child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_events.length >= _total) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: Text(
            '${_events.length} of $_total recorded events',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: OutlinedButton(
          onPressed: () => _load(append: true),
          child: Text('Load more (${_events.length} of $_total)'),
        ),
      ),
    );
  }

  Widget _messageWithRetry(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: () => _load(), child: const Text('Retry')),
        ],
      ),
    ),
  );

  Widget _activityCard(AdminSystemActivity item) {
    final warning = item.isWarning;
    final accent = warning ? const Color(0xFF9A5A30) : AppColors.green;
    final icon = warning ? Icons.warning_amber_rounded : Icons.check_circle_outline;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.cardBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.displayText,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                if (item.metadata.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    item.metadata,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            item.timeLabel,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
