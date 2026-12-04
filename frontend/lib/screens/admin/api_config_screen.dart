
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/auth_state.dart';
import '../../services/admin_settings_service.dart';
import '../../theme.dart';

/// US#19 — Manage external API configuration metadata.
/// The original colored cards and text-field styling are preserved.
/// Keys must be configured on the FastAPI host, not entered into Flutter.
class ApiConfigScreen extends StatefulWidget {
  const ApiConfigScreen({super.key});

  @override
  State<ApiConfigScreen> createState() => _ApiConfigScreenState();
}

class _ApiConfigScreenState extends State<ApiConfigScreen> {
  final _recipeEndpointController = TextEditingController();
  final _recipeKeyController = TextEditingController();
  final _foodEndpointController = TextEditingController();
  final _foodKeyController = TextEditingController();
  final _api = AdminSettingsService();

  bool _recipeEnabled = false;
  bool _foodEnabled = false;
  bool _recipeKeyReady = false;
  bool _foodKeyReady = false;
  bool _busy = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _recipeEndpointController.dispose();
    _recipeKeyController.dispose();
    _foodEndpointController.dispose();
    _foodKeyController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final token = context.read<AuthState>().accessToken;
      if (token == null) {
        throw StateError('Please log in as an admin.');
      }

      final data = await _api.getExternalConfigs(token);
      final recipe = data['recipe'] ?? <String, dynamic>{};
      final food = data['food'] ?? <String, dynamic>{};

      if (!mounted) return;

      setState(() {
        _recipeEndpointController.text =
            recipe['base_url']?.toString() ?? '';
        _recipeKeyController.text =
            recipe['api_key_env_var']?.toString() ?? '';
        _recipeEnabled = recipe['is_enabled'] == true;
        _recipeKeyReady = recipe['key_configured'] == true;

        _foodEndpointController.text =
            food['base_url']?.toString() ?? '';
        _foodKeyController.text =
            food['api_key_env_var']?.toString() ?? '';
        _foodEnabled = food['is_enabled'] == true;
        _foodKeyReady = food['key_configured'] == true;

        _loaded = true;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load external API settings: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  bool _hasConfiguration(
    TextEditingController url,
    TextEditingController key,
    bool enabled,
  ) {
    return url.text.trim().isNotEmpty ||
        key.text.trim().isNotEmpty ||
        enabled;
  }

  bool _validConfiguration(String url, String key) {
    final uri = Uri.tryParse(url);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment) {
      return false;
    }

    return key.isEmpty ||
        RegExp(r'^[A-Z][A-Z0-9_]*$').hasMatch(key);
  }

  Future<void> _handleSave() async {
    if (_busy || !_loaded) return;

    final recipeUrl = _recipeEndpointController.text.trim();
    final recipeKey = _recipeKeyController.text.trim();
    final foodUrl = _foodEndpointController.text.trim();
    final foodKey = _foodKeyController.text.trim();

    final saveRecipe = _hasConfiguration(
      _recipeEndpointController,
      _recipeKeyController,
      _recipeEnabled,
    );

    final saveFood = _hasConfiguration(
      _foodEndpointController,
      _foodKeyController,
      _foodEnabled,
    );

    if (!saveRecipe && !saveFood) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter at least one provider configuration.'),
        ),
      );
      return;
    }

    if ((saveRecipe &&
            !_validConfiguration(recipeUrl, recipeKey)) ||
        (saveFood &&
            !_validConfiguration(foodUrl, foodKey))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Each configured provider needs a valid HTTPS URL. '
            'Key variable names must use capital letters, numbers and underscores.',
          ),
        ),
      );
      return;
    }

    setState(() => _busy = true);

    try {
      final token = context.read<AuthState>().accessToken;
      if (token == null) {
        throw StateError('Please log in as an admin.');
      }

      if (saveRecipe) {
        await _api.setExternalConfig(
          token,
          'recipe',
          baseUrl: recipeUrl,
          apiKeyEnvVar: recipeKey,
          enabled: _recipeEnabled,
        );
      }

      if (saveFood) {
        await _api.setExternalConfig(
          token,
          'food',
          baseUrl: foodUrl,
          apiKeyEnvVar: foodKey,
          enabled: _foodEnabled,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('External API settings saved'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save API settings: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  String _status(bool enabled, bool hasUrl, bool keyReady) {
    if (!hasUrl) return 'Not configured';
    if (!enabled) return 'Disabled';
    if (!keyReady) return 'Key missing';

    return 'Configured';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: AppColors.textPrimary,
        ),
        title: const Text(
          'External API Config',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontFamily: 'Fraunces',
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  const Text(
                    'RECIPE DATA SERVICE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _serviceCard(
                    statusLabel: _status(
                      _recipeEnabled,
                      _recipeEndpointController.text.trim().isNotEmpty,
                      _recipeKeyReady,
                    ),
                    statusColor: AppColors.green,
                    statusBg: const Color(0xFFE7F0EA),
                    endpointController: _recipeEndpointController,
                    keyController: _recipeKeyController,
                    enabled: _recipeEnabled,
                    onEnabledChanged: (v) {
                      setState(() => _recipeEnabled = v);
                    },
                    footer: const Text(
                      'Configuration only. Provider connectivity is not tested.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                    cardColor: Colors.white,
                    cardBorder: AppColors.cardBorder,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'FOOD DATABASE SERVICE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _serviceCard(
                    statusLabel: _status(
                      _foodEnabled,
                      _foodEndpointController.text.trim().isNotEmpty,
                      _foodKeyReady,
                    ),
                    statusColor: const Color(0xFF9A5A30),
                    statusBg: const Color(0xFFF6DCC4),
                    endpointController: _foodEndpointController,
                    keyController: _foodKeyController,
                    enabled: _foodEnabled,
                    onEnabledChanged: (v) {
                      setState(() => _foodEnabled = v);
                    },
                    footer: const Text(
                      'Set the API key on the backend server. '
                      'No live connection check has run.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF7A4A28),
                      ),
                    ),
                    cardColor: const Color(0xFFFBEADF),
                    cardBorder: const Color(0xFFF0CBAE),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _busy || !_loaded ? null : _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    _busy ? 'Loading...' : 'Save changes',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _serviceCard({
    required String statusLabel,
    required Color statusColor,
    required Color statusBg,
    required TextEditingController endpointController,
    required TextEditingController keyController,
    required bool enabled,
    required ValueChanged<bool> onEnabledChanged,
    required Widget footer,
    required Color cardColor,
    required Color cardBorder,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: cardBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Status',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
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
          const SizedBox(height: 12),
          const Text(
            'API endpoint',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          _inlineField(endpointController),
          const SizedBox(height: 12),
          const Text(
            'API key env var (not the secret)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          _inlineField(keyController),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Enable provider',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Switch(
                value: enabled,
                onChanged: _busy || !_loaded
                    ? null
                    : onEnabledChanged,
                activeColor: AppColors.green,
              ),
            ],
          ),
          const SizedBox(height: 10),
          footer,
        ],
      ),
    );
  }

  Widget _inlineField(TextEditingController controller) {
    return TextField(
      controller: controller,
      enabled: !_busy && _loaded,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: AppColors.cardBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: AppColors.cardBorder,
          ),
        ),
      ),
    );
  }
}
