import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_registered_users_service.dart';
import '../../theme.dart';
import '../../widgets/admin_bottom_nav.dart';

/// US#15 — Read-only registered user overview, backed by FastAPI and MySQL.
/// This screen intentionally does not claim to know last-active dates, since
/// the backend currently has no reliable user last-seen field.
class RegisteredUsersScreen extends StatefulWidget {
  const RegisteredUsersScreen({super.key});

  @override
  State<RegisteredUsersScreen> createState() => _RegisteredUsersScreenState();
}

class _RegisteredUsersScreenState extends State<RegisteredUsersScreen> {
  final _service = AdminRegisteredUsersService();
  static const int _pageSize = 50;

  AdminRegisteredUsersSummary? _summary;
  List<AdminRegisteredUser> _users = [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please sign in with an administrator account.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await _service.getSummary(token);
      final page = await _service.getUsers(token, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _users = page.items;
        _total = page.total;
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

  Future<void> _loadMore() async {
    if (_loadingMore || _users.length >= _total) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _service.getUsers(
        token,
        limit: _pageSize,
        offset: _users.length,
      );
      if (!mounted) return;
      setState(() {
        _users = [..._users, ...page.items];
        _total = page.total;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load more users: $error')),
      );
    }
  }

  String _registrationDate(DateTime? date) {
    if (date == null) return 'Registration date unavailable';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return 'Registered ${date.day} ${months[date.month - 1]} ${date.year}';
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
          'Registered Users',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontFamily: 'Fraunces',
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh registered users',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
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
                              ElevatedButton(
                                onPressed: _load,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        children: [
                          const Text(
                            'Monitor signup activity and status across the app, '
                            'independent of individual profile or account edits.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: _statTile('TOTAL', '${_summary?.total ?? 0}')),
                              const SizedBox(width: 10),
                              Expanded(child: _statTile('NEW/7D', '${_summary?.newLast7Days ?? 0}')),
                              const SizedBox(width: 10),
                              Expanded(child: _statTile('SUSPENDED', '${_summary?.suspended ?? 0}')),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text('${_summary?.total ?? _total} USERS', style: AppTextStyles.label),
                          const SizedBox(height: 10),
                          if (_users.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Text(
                                'No registered users found.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ),
                          for (final user in _users) ...[
                            _userRow(user),
                            const SizedBox(height: 10),
                          ],
                          if (_users.length < _total)
                            Center(
                              child: TextButton(
                                onPressed: _loadingMore ? null : _loadMore,
                                child: Text(_loadingMore
                                    ? 'Loading…'
                                    : 'Load more (${_users.length} of $_total shown)'),
                              ),
                            ),
                        ],
                      ),
          ),
          const SizedBox(
            height: 76,
            child: AdminBottomNav(currentIndex: 4),
          ),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value) {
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
          Text(label, style: AppTextStyles.label.copyWith(fontSize: 10)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Fraunces',
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _userRow(AdminRegisteredUser user) {
    final statusLabel = switch (user.status.toUpperCase()) {
      'ACTIVE' => 'Active',
      'SUSPENDED' => 'Suspended',
      _ => user.status,
    };
    final statusColor = switch (user.status.toUpperCase()) {
      'ACTIVE' => AppColors.green,
      'SUSPENDED' => AppColors.orange,
      _ => AppColors.textMuted,
    };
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
                Text(
                  user.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_registrationDate(user.createdAt)} · ${user.email}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
