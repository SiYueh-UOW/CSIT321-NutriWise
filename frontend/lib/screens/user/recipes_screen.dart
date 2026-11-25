
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/recipe.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';
import 'recipe_detail_screen.dart';

/// US#60 search recipes, #61 create, #65 saved recipes.
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  final _controller = TextEditingController();

  String _query = '';
  RecipeFilter _filter = RecipeFilter.all;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _filterLabel(RecipeFilter filter) => switch (filter) {
        RecipeFilter.all => 'All',
        RecipeFilter.saved => 'Saved',
        RecipeFilter.mine => 'My recipes',
      };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final results = state.searchRecipes(_query, _filter);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'NUTRITION LIBRARY',
                    style: AppTextStyles.label,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Recipes',
                    style: AppTextStyles.heading.copyWith(
                      fontSize: 25,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Discover meals and save your favourites.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // SCROLLABLE CONTENT
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                children: [
                  // PERSONAL RECOMMENDATIONS
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    onTap: () {
                      Navigator.pushNamed(context, '/recommendations');
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF1E9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_outlined,
                            color: AppColors.green,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Meal ideas for you',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Based on your remaining calories and nutrients',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // CREATE RECIPE
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'EXPLORE RECIPES',
                          style: AppTextStyles.label,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(context, '/recipe-edit');
                        },
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Create'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.green,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // SEARCH
                  TextField(
                    controller: _controller,
                    onChanged: (value) {
                      setState(() => _query = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search recipes',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.textMuted,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _controller.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.cardBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.cardBorder,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColors.green,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // FILTERS
                  Wrap(
                    spacing: 8,
                    children: RecipeFilter.values.map((filter) {
                      return ChoiceChip(
                        label: Text(_filterLabel(filter)),
                        selected: _filter == filter,
                        selectedColor: AppColors.chipBg,
                        onSelected: (_) {
                          setState(() => _filter = filter);
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 16),

                  // RESULT COUNT
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'AVAILABLE RECIPES',
                          style: AppTextStyles.label,
                        ),
                      ),
                      Text(
                        '${results.length} found',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // EMPTY STATE
                  if (results.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.menu_book_outlined,
                            size: 46,
                            color: AppColors.green,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No recipes found',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Try another search or explore a different filter.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _filter = RecipeFilter.all;
                                _query = '';
                                _controller.clear();
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Show all recipes'),
                          ),
                        ],
                      ),
                    ),

                  // RECIPE CARDS
                  for (final recipe in results)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.fromLTRB(
                          14,
                          14,
                          4,
                          14,
                        ),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/recipe-detail',
                            arguments: RecipeDetailArgs(
                              recipeId: recipe.id,
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF1E9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.restaurant_menu_outlined,
                                color: AppColors.greenDark,
                                size: 21,
                              ),
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    recipe.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${recipe.kcal.toStringAsFixed(0)} kcal'
                                    ' · '
                                    '${recipe.protein.toStringAsFixed(0)} g protein',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${recipe.omega3.toStringAsFixed(1)} g omega-3',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (recipe.isMine)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 6),
                                      child: Text(
                                        'MY RECIPE',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppColors.green,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),

                            IconButton(
                              tooltip: state.savedRecipeIds.contains(recipe.id)
                                  ? 'Remove saved recipe'
                                  : 'Save recipe',
                              icon: Icon(
                                state.savedRecipeIds.contains(recipe.id)
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: state.savedRecipeIds.contains(recipe.id)
                                    ? AppColors.orange
                                    : AppColors.textMuted,
                              ),
                              onPressed: () {
                                context
                                    .read<AppState>()
                                    .toggleSavedRecipe(recipe.id);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // FIXED BOTTOM NAVIGATION
            const UserBottomNav(currentIndex: 3),
          ],
        ),
      ),
    );
  }
}
