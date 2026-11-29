import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/recommendations_service.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';
import 'recommendation_recipe_detail_screen.dart';

/// US#52-59: MySQL-backed meal recommendations and explanations.
/// This screen intentionally does not use AppState demo recipes.
class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key});

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  bool _loading = true;
  String? _error;
  RecommendationsResponse? _data;
  int _requestNumber = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadRecommendations();
    });
  }

  Future<void> _loadRecommendations() async {
    final requestNumber = ++_requestNumber;
    final token = context.read<AuthState>().accessToken;

    if (token == null || token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please log in again to view meal recommendations.';
        _data = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await RecommendationsService().getRecommendations(token);
      if (!mounted || requestNumber != _requestNumber) return;
      setState(() {
        _data = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestNumber != _requestNumber) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _editGoals() async {
    await Navigator.pushNamed(context, '/goals');
    if (mounted) await _loadRecommendations();
  }

  void _openRecipe(RecommendedRecipe recipe) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecommendationRecipeDetailScreen(recipe: recipe),
      ),
    );
  }

  Widget _intro(RecommendationsResponse data) {
    final remaining = data.remainingCaloriesKcal;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            remaining > 0
                ? '${remaining.toStringAsFixed(0)} kcal left today'
                : 'Your calorie target has been reached today',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.greenDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            data.diets.isEmpty
                ? 'Diet filter: none set'
                : 'Diet filter: ${data.diets.join(', ')}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          Text(
            data.allergies.isEmpty
                ? 'Allergens recorded: none'
                : 'Allergens recorded: ${data.allergies.join(', ')}',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (data.customNutrientGaps.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Additional nutrient goals',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 5),
            for (final gap in data.customNutrientGaps.take(4))
              Text(
                gap.remainingAmount == null
                    ? '${gap.name}: incomplete intake data'
                    : '${gap.name}: ${gap.remainingAmount!.toStringAsFixed(2)} ${gap.unit} remaining',
                style: const TextStyle(fontSize: 12,
                  color: AppColors.textSecondary),
              ),
            if (data.customNutrientGaps.length > 4)
              const Text('More targets in Goals & preferences',
                style: TextStyle(fontSize: 11,
                  color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 4),
          InkWell(
            onTap: _editGoals,
            child: const Text(
              'Change in Goals & preferences',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.green,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _warnings(List<String> warnings) {
    if (warnings.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Important information',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            for (final warning in warnings)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '• $warning',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _recipeCard(RecommendedRecipe recipe) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => _openRecipe(recipe),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    recipe.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (recipe.omega3Rich)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.chipBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Omega-3 rich',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${recipe.caloriesKcal.toStringAsFixed(0)} kcal · '
              '${recipe.proteinG.toStringAsFixed(0)} g protein per serving',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            for (final reason in recipe.reasons.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• $reason',
                  style: const TextStyle(fontSize: 12, height: 1.35),
                ),
              ),
            if (recipe.allergenReviewStatus != 'VERIFIED') ...[
              const SizedBox(height: 6),
              const Text(
                'Allergen information not verified',
                style: TextStyle(fontSize: 11, color: AppColors.orange),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: appBarFor(
        'Meal ideas',
        actions: [
          IconButton(
            tooltip: 'Refresh recommendations',
            onPressed: _loading ? null : _loadRecommendations,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: const SizedBox(
        height: 76,
        child: UserBottomNav(currentIndex: 3),
      ),
      body: RefreshIndicator(
        onRefresh: _loadRecommendations,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 50),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null) ...[
              AppCard(
                child: Column(
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _loadRecommendations,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ] else if (data != null) ...[
              _intro(data),
              _warnings(data.warnings),
              const SizedBox(height: 12),
              if (data.recommendations.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: Center(
                    child: Text(
                      data.allergies.isNotEmpty
                          ? 'No eligible recipes have verified allergen information '
                              'for your saved restrictions. Sample recipes may '
                              'still be awaiting allergen review.'
                          : data.remainingCaloriesKcal <= 0
                              ? 'No recipes fit your current calorie target. '
                                  'Review your goals if needed.'
                              : 'No database recipes match your current '
                                  'preferences and calorie target.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),
              for (final recipe in data.recommendations) _recipeCard(recipe),
            ],
          ],
        ),
      ),
    );
  }
}
