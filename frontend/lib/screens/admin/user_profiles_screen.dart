import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/admin_profiles_service.dart';
import '../../theme.dart';
import '../../widgets/admin_bottom_nav.dart';

/// Admin User Profiles — live profile list from MySQL.
/// Read-only at this stage; profile creation/editing comes next.
class UserProfilesScreen extends StatefulWidget {
  const UserProfilesScreen({super.key});

  @override
  State<UserProfilesScreen> createState() => _UserProfilesScreenState();
}

class _UserProfilesScreenState extends State<UserProfilesScreen> {
  static const int _pageSize = 50;

  final _service = AdminProfilesService();
  final _searchController = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;
  List<AdminProfileRecord> _profiles = [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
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
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final requestId = ++_requestId;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in with an administrator account.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
    });
    try {
      final result = await _service.getProfiles(
        token, limit: _pageSize, query: _searchController.text,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _profiles = result.items;
        _total = result.total;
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
    if (_loading || _loadingMore || _profiles.length >= _total) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) return;
    final requestId = _requestId;
    setState(() => _loadingMore = true);
    try {
      final result = await _service.getProfiles(
        token,
        limit: _pageSize,
        offset: _profiles.length,
        query: _searchController.text,
      );
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _profiles = [..._profiles, ...result.items];
        _total = result.total;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load more profiles: $error')),
      );
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reload);
  }

  Future<void> _openCreateProfile() async {
    final created = await Navigator.pushNamed(context, '/user-profile-create');
    if (mounted && created == true) {
      await _reload();
    }
  }

  Future<void> _openProfile(AdminProfileRecord profile) async {
    await Navigator.pushNamed(
      context,
      '/user-profile-detail',
      arguments: profile.toRouteProfile(),
    );
    if (mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('User Profiles', style: TextStyle(
          color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18,
        )),
        actions: [
          IconButton(
            tooltip: 'Refresh profiles',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _reload,
          ),
          IconButton(
            tooltip: 'Create profile',
            icon: const Icon(Icons.add),
            onPressed: _openCreateProfile,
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
                hintText: 'Search user profiles',
                prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textMuted),
                suffixIcon: _searchController.text.isEmpty ? null : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: () { _searchController.clear(); _reload(); },
                ),
                filled: true, fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.cardBorder)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.cardBorder)),
              ),
            ),
          ),
          Expanded(child: _buildContent()),
          const SizedBox(height: 76, child: AdminBottomNav(currentIndex: 1)),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          TextButton.icon(onPressed: _reload, icon: const Icon(Icons.refresh), label: const Text('Retry')),
        ]),
      ));
    }
    if (_profiles.isEmpty) {
      return Center(child: Text(
        _searchController.text.trim().isEmpty
          ? 'No user profiles found in the database.'
          : 'No profiles match your search.',
        style: const TextStyle(color: AppColors.textMuted),
      ));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      itemCount: _profiles.length + (_profiles.length < _total ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _profiles.length) {
          return Padding(
            padding: const EdgeInsets.all(12),
            child: Center(child: _loadingMore
              ? const CircularProgressIndicator()
              : OutlinedButton(
                  onPressed: _loadMore,
                  child: Text('Load more (${_profiles.length} of $_total)'),
                )),
          );
        }
        final profile = _profiles[index];
        final isSuspended = profile.accountStatus.toUpperCase() == 'SUSPENDED';
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openProfile(profile),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white,
                border: Border.all(color: AppColors.cardBorder),
                borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.displayName, style: const TextStyle(fontSize: 14,
                      fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(profile.email, style: const TextStyle(fontSize: 12,
                      color: AppColors.textSecondary)),
                  ],
                )),
                if (isSuspended)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.orange.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999)),
                    child: const Text('Suspended', style: TextStyle(fontSize: 11,
                      color: AppColors.orange, fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
              ]),
            ),
          ),
        );
      },
    );
  }
}
