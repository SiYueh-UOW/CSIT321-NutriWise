import 'package:flutter/material.dart';
import '../../theme.dart';

/// US#19 — Manage external API configurations (recipe/food data services)
/// so those integrations keep working.
class ApiConfigScreen extends StatefulWidget {
  const ApiConfigScreen({super.key});

  @override
  State<ApiConfigScreen> createState() => _ApiConfigScreenState();
}

class _ApiConfigScreenState extends State<ApiConfigScreen> {
  // TODO: pre-fill these from the backend's current external API config
  // (there is no external-API-config endpoint on the backend yet, and the
  // status labels/footers below — "Connected", "Key expiring soon", "Last
  // successful check: 12 minutes ago", etc. — are all hardcoded placeholder
  // text, not real data). Steps to wire this up once the backend team adds
  // a config endpoint:
  //   1. Add a method such as:
  //        Future<ApiConfig> getApiConfig(String token) async { ... }
  //      that GETs the saved endpoints/keys/status from e.g. /admin/api-config.
  //   2. Replace the hardcoded initial text below with values loaded in
  //      initState() (show a loading spinner until the GET returns), and
  //      replace the hardcoded statusLabel/statusColor/footer text passed
  //      into _serviceCard(...) in build() with real fields from that
  //      response instead.
  final _recipeEndpointController = TextEditingController(text: 'https://api.recipedata.example.com/v2');
  final _recipeKeyController = TextEditingController(text: '••••••••••••3F2A');
  final _foodEndpointController = TextEditingController(text: 'https://api.fooddb.example.com/v1');
  final _foodKeyController = TextEditingController(text: '••••••••••••91CE');

  @override
  void dispose() {
    _recipeEndpointController.dispose();
    _recipeKeyController.dispose();
    _foodEndpointController.dispose();
    _foodKeyController.dispose();
    super.dispose();
  }

  void _handleSave() {
    // TODO: call backend to update the external API configuration with
    // the endpoint/key values above (endpoint does not exist yet). Steps
    // to wire this up once the backend team adds it:
    //   1. Add a method such as:
    //        Future<void> updateApiConfig(String token, {required String recipeEndpoint,
    //            required String recipeKey, required String foodEndpoint, required String foodKey}) async { ... }
    //      that PUTs the four field values to e.g. /admin/api-config.
    //   2. Call it here in a try/catch and only pop on success, e.g.:
    //        try {
    //          await ApiConfigService().updateApiConfig(token,
    //            recipeEndpoint: _recipeEndpointController.text.trim(),
    //            recipeKey: _recipeKeyController.text.trim(),
    //            foodEndpoint: _foodEndpointController.text.trim(),
    //            foodKey: _foodKeyController.text.trim());
    //          if (!mounted) return;
    //          showSuccessMessage(context, 'API configuration saved.');
    //          Navigator.pop(context);
    //        } catch (e) {
    //          showErrorMessage(context, 'Could not save API configuration: $e');
    //        }
    //      (import '../../widgets/app_message.dart' for the two helpers above.)
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('External API Config', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 18)),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  const Text('RECIPE DATA SERVICE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                  const SizedBox(height: 10),
                  _serviceCard(
                    statusLabel: 'Connected',
                    statusColor: AppColors.green,
                    statusBg: const Color(0xFFE7F0EA),
                    endpointController: _recipeEndpointController,
                    keyController: _recipeKeyController,
                    footer: const Text('Last successful check: 12 minutes ago', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    cardColor: Colors.white,
                    cardBorder: AppColors.cardBorder,
                  ),
                  const SizedBox(height: 20),
                  const Text('FOOD DATABASE SERVICE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                  const SizedBox(height: 10),
                  _serviceCard(
                    statusLabel: 'Key expiring soon',
                    statusColor: const Color(0xFF9A5A30),
                    statusBg: const Color(0xFFF6DCC4),
                    endpointController: _foodEndpointController,
                    keyController: _foodKeyController,
                    footer: const Text('Expires in 6 days — update the key before it lapses.', style: TextStyle(fontSize: 11, color: Color(0xFF7A4A28))),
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
                  onPressed: _handleSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Save changes', style: TextStyle(fontWeight: FontWeight.w600)),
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
              const Text('Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(999)),
                child: Text(statusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('API endpoint', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _inlineField(endpointController),
          const SizedBox(height: 12),
          const Text('API key', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _inlineField(keyController, obscure: true),
          const SizedBox(height: 12),
          footer,
        ],
      ),
    );
  }

  Widget _inlineField(TextEditingController controller, {bool obscure = false}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
    );
  }
}
