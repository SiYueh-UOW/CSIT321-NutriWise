import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/auth_state.dart';
import '../../services/recipe_library_service.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';
import 'library_recipe_detail_screen.dart';
import 'recipe_edit_screen.dart';

/// US#60-65: MySQL-backed recipe search, create, edit, delete and favourites.
/// Existing demo AppState is not used for recipe records.
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

enum _RecipeFilter { all, saved, mine }

class _RecipesScreenState extends State<RecipesScreen> {
  final _controller = TextEditingController();
  final _service = RecipeLibraryService();

  String _query = '';
  _RecipeFilter _filter = _RecipeFilter.all;
  List<LibraryRecipe> _recipes = [];
  Set<int> _savedIds = {};
  final Set<int> _savingIds = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadRecipes();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadRecipes() async {
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      setState(() { _loading = false; _error = 'Please log in again.'; });
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final recipes = await _service.getRecipes(token);
      if (!mounted) return;
      setState(() {
        _recipes = recipes;
        _savedIds = recipes.where((r) => r.isSaved)
            .map((r) => r.recipeId).toSet();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = '$e'; });
    }
  }

  Future<void> _toggleSaved(LibraryRecipe recipe) async {
    if (_savingIds.contains(recipe.recipeId)) return;
    final token = context.read<AuthState>().accessToken;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }
    final next = !_savedIds.contains(recipe.recipeId);
    setState(() => _savingIds.add(recipe.recipeId));
    try {
      await _service.setFavourite(token, recipe.recipeId, next);
      if (!mounted) return;
      setState(() {
        if (next) {
          _savedIds.add(recipe.recipeId);
        } else {
          _savedIds.remove(recipe.recipeId);
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update saved recipes: $e')),
      );
    } finally {
      if (mounted) setState(() => _savingIds.remove(recipe.recipeId));
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => const RecipeEditScreen(),
    ));
    if (!mounted) return;
    if (created == true) {
      await _loadRecipes();
      if (!mounted) return;
      setState(() { _query = ''; _controller.clear(); _filter = _RecipeFilter.mine; });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recipe saved to MySQL.')),
      );
    }
  }

  Future<void> _openDetails(LibraryRecipe recipe) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => LibraryRecipeDetailScreen(recipe: recipe),
    ));
    if (!mounted) return;
    if (changed == true) await _loadRecipes();
  }

  String _filterLabel(_RecipeFilter filter) => switch (filter) {
        _RecipeFilter.all => 'All',
        _RecipeFilter.saved => 'Saved',
        _RecipeFilter.mine => 'My recipes',
      };

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase().trim();
    final results = _recipes.where((recipe) {
      if (!recipe.name.toLowerCase().contains(q)) return false;
      if (_filter == _RecipeFilter.saved && !_savedIds.contains(recipe.recipeId)) {
        return false;
      }
      if (_filter == _RecipeFilter.mine && !recipe.isMine) return false;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('NUTRITION LIBRARY', style: AppTextStyles.label),
                  const SizedBox(height: 4),
                  Text('Recipes', style: AppTextStyles.heading.copyWith(fontSize: 25)),
                  const SizedBox(height: 3),
                  const Text('Discover meals and save your favourites.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadRecipes,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      onTap: () => Navigator.pushNamed(context, '/recommendations'),
                      child: const Row(
                        children: [
                          Icon(Icons.auto_awesome_outlined, color: AppColors.green),
                          SizedBox(width: 14),
                          Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Meal ideas for you', style: TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w700)),
                              SizedBox(height: 4),
                              Text('Based on your remaining calories and nutrients',
                                  style: TextStyle(fontSize: 11,
                                      color: AppColors.textSecondary)),
                            ],
                          )),
                          Icon(Icons.chevron_right, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(children: [
                      const Expanded(child: Text('EXPLORE RECIPES',
                          style: AppTextStyles.label)),
                      TextButton.icon(
                        onPressed: _openCreate,
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Create'),
                        style: TextButton.styleFrom(foregroundColor: AppColors.green),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _controller,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search recipes',
                        prefixIcon: const Icon(Icons.search,
                            color: AppColors.textMuted),
                        suffixIcon: _query.isEmpty ? null : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () { _controller.clear(); setState(() => _query = ''); },
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: _RecipeFilter.values.map((filter) => ChoiceChip(
                        label: Text(_filterLabel(filter)),
                        selected: _filter == filter,
                        selectedColor: AppColors.chipBg,
                        onSelected: (_) => setState(() => _filter = filter),
                      )).toList(),
                    ),
                    const SizedBox(height: 12),
                    const Text('Browse-only recipes: allergen information may be unverified. '
                        'These listings are not allergy-safe recommendations.',
                        style: TextStyle(fontSize: 11,
                            color: AppColors.textSecondary)),
                    const SizedBox(height: 16),
                    Row(children: [
                      const Expanded(child: Text('AVAILABLE RECIPES',
                          style: AppTextStyles.label)),
                      Text('${_loading ? '...' : results.length} found',
                          style: const TextStyle(color: AppColors.textSecondary,
                              fontSize: 11)),
                    ]),
                    const SizedBox(height: 10),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      Column(children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(onPressed: _loadRecipes, child: const Text('Retry')),
                      ])
                    else if (results.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(child: Text('No recipes match this search or filter.')),
                      )
                    else
                      for (final recipe in results)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
                            onTap: () => _openDetails(recipe),
                            child: Row(children: [
                              Container(
                                width: 44, height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAF1E9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.restaurant_menu_outlined,
                                  color: AppColors.greenDark, size: 21),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(recipe.name, style: const TextStyle(
                                      fontSize: 13, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 5),
                                  Text('${recipe.caloriesKcal.toStringAsFixed(0)} kcal · '
                                      '${recipe.proteinG.toStringAsFixed(0)} g protein',
                                      style: const TextStyle(fontSize: 11,
                                          color: AppColors.textSecondary)),
                                  const SizedBox(height: 3),
                                  Text(recipe.omega3G == null
                                      ? 'Omega-3: unknown'
                                      : '${recipe.omega3G!.toStringAsFixed(1)} g omega-3',
                                      style: const TextStyle(fontSize: 11,
                                          color: AppColors.textSecondary)),
                                  if (recipe.isMine)
                                    const Text('MY RECIPE', style: TextStyle(
                                        fontSize: 10, color: AppColors.green)),
                                ],
                              )),
                              IconButton(
                                tooltip: _savedIds.contains(recipe.recipeId)
                                    ? 'Remove saved recipe' : 'Save recipe',
                                onPressed: _savingIds.contains(recipe.recipeId)
                                    ? null : () => _toggleSaved(recipe),
                                icon: Icon(_savedIds.contains(recipe.recipeId)
                                    ? Icons.favorite : Icons.favorite_border,
                                    color: _savedIds.contains(recipe.recipeId)
                                        ? AppColors.orange : AppColors.textMuted),
                              ),
                            ]),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const UserBottomNav(currentIndex: 3),
          ],
        ),
      ),
    );
  }
}
