import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../models/app_models.dart';
import '../../services/admin_registered_users_service.dart';
import '../../theme.dart';
import '../../widgets/admin_bottom_nav.dart';

/// US#9/#12 — Browse and search real MySQL user accounts via GET /admin/users.
///
/// Preserves the visual style of SimpleListScreen without altering the shared
/// widget. Search and paging happen on the server, so the user list is not
/// capped at the first 50 accounts. Create/Edit screens are separate tasks.
class UserAccountsScreen extends StatefulWidget {
  const UserAccountsScreen({super.key});

  @override
  State<UserAccountsScreen> createState() => _UserAccountsScreenState();
}

class _UserAccountsScreenState extends State<UserAccountsScreen> {
  static const int _pageSize = 50;

  final _service = AdminRegisteredUsersService();
  final _searchController = TextEditingController();
  Timer? _debounce;
  int _requestGeneration = 0;

  List<AdminRegisteredUser> _accounts = [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFirstPage());
  }

  @override
  void dispose() {
    _requestGeneration++;
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFirstPage() async {
    final generation = ++_requestGeneration;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = 'Please sign in with an administrator account.';
      });
      return;
    }

    final search = _searchController.text.trim();
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
    });

    try {
      final page = await _service.getUsers(
        token,
        limit: _pageSize,
        query: search,
      );
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _accounts = page.items;
        _total = page.total;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _loading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _accounts.length >= _total) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;

    final generation = _requestGeneration;
    final search = _searchController.text.trim();
    final offset = _accounts.length;
    setState(() => _loadingMore = true);

    try {
      final page = await _service.getUsers(
        token,
        limit: _pageSize,
        offset: offset,
        query: search,
      );
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _accounts = [..._accounts, ...page.items];
        _total = page.total;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load more accounts: $error')),
      );
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      _loadFirstPage,
    );
  }

  Future<void> _openCreate() async {
    await Navigator.pushNamed(context, '/user-account-create');
    if (mounted) await _loadFirstPage();
  }

  Future<void> _openEdit(AdminRegisteredUser user) async {
    // The current Edit screen expects the original UserAccount route argument.
    // API full_name is displayed as the closest existing 'username' field;
    // the database does not currently have a separate username column.
    final account = UserAccount(
      id: '${user.id}',
      username: user.displayName,
      email: user.email,
      suspended: user.status.toUpperCase() == 'SUSPENDED',
    );
    await Navigator.pushNamed(
      context,
      '/user-account-edit',
      arguments: account,
    );
    if (mounted) await _loadFirstPage();
  }

  String _statusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return 'Active';
      case 'SUSPENDED':
        return 'Suspended';
      default:
        return status.isEmpty ? 'Unknown' : status;
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return AppColors.green;
      case 'SUSPENDED':
        return AppColors.orange;
      default:
        return AppColors.textMuted;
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
          'User Accounts',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontFamily: 'Fraunces',
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh accounts',
            onPressed: _loading ? null : _loadFirstPage,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Create user account',
            onPressed: _openCreate,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search user accounts',
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          _debounce?.cancel();
                          _loadFirstPage();
                        },
                      ),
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
          ),
          Expanded(child: _buildContent()),
          const SizedBox(
            height: 76,
            child: AdminBottomNav(currentIndex: 2),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadFirstPage,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_accounts.isEmpty) {
      return Center(
        child: Text(
          _searchController.text.trim().isEmpty
              ? 'No user accounts found.'
              : 'No accounts match your search.',
          style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      itemCount: _accounts.length + 2,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${_accounts.length} of $_total accounts shown',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          );
        }
        if (index == _accounts.length + 1) {
          if (_accounts.length >= _total) return const SizedBox.shrink();
          return Center(
            child: TextButton(
              onPressed: _loadingMore ? null : _loadMore,
              child: Text(_loadingMore ? 'Loading...' : 'Load more accounts'),
            ),
          );
        }

        final user = _accounts[index - 1];
        final color = _statusColor(user.status);
        return InkWell(
          onTap: () => _openEdit(user),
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
                      Text(
                        user.displayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _statusLabel(user.status),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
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
    );
  }
}
