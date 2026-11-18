import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// US#60 — search for recipes, to discover meals to prepare.
/// Also hosts "My recipes" (saved recipes, US#65) as a second tab.
class RecipeSearchScreen extends StatefulWidget {
  const RecipeSearchScreen({super.key});

  @override
  State<RecipeSearchScreen> createState() => _RecipeSearchScreenState();
}

class _RecipeSearchScreenState extends State<RecipeSearchScreen> {
  final _searchController = TextEditingController();
  int _tab = 0; // 0 = Discover, 1 = My recipes

  // TODO: replace with real search results from the backend (US#60).
  final _discoverRecipes = const [
    Recipe(
      id: 'r1',
      name: 'Baked salmon with greens',
      kcal: '420 kcal',
      protein: '34g protein',
      prepTime: '25 min',
      ingredients: [
        '1 salmon fillet (180g)',
        '2 cups mixed greens',
        '1 tbsp olive oil',
        '1/2 lemon, juiced',
      ],
      steps: [
        '1. Preheat oven to 200°C.',
        '2. Season salmon and bake for 15 minutes.',
        '3. Toss greens with olive oil and lemon, serve alongside.',
      ],
    ),
    Recipe(
      id: 'r2',
      name: 'Walnut & spinach salad',
      kcal: '280 kcal',
      protein: '12g protein',
      prepTime: '10 min',
      ingredients: [
        '2 cups baby spinach',
        '1/4 cup walnuts',
        '1/2 avocado, sliced',
        '1 tbsp balsamic vinaigrette',
      ],
      steps: [
        '1. Toss spinach and walnuts in a bowl.',
        '2. Top with sliced avocado.',
        '3. Drizzle with vinaigrette and serve.',
      ],
    ),
    Recipe(
      id: 'r3',
      name: 'Chicken & quinoa bowl',
      kcal: '390 kcal',
      protein: '32g protein',
      prepTime: '20 min',
      ingredients: [
        '1 cooked chicken breast, sliced',
        '1 cup cooked quinoa',
        '1/2 cup cherry tomatoes',
        '1 tbsp olive oil',
      ],
      steps: [
        '1. Cook quinoa according to package instructions.',
        '2. Slice the chicken breast.',
        '3. Combine quinoa, chicken and tomatoes; drizzle with olive oil.',
      ],
    ),
  ];

  // TODO: replace with the user's real saved recipes from the backend (US#65).
  final _myRecipes = const [
    Recipe(
      id: 'r1',
      name: 'Baked salmon with greens',
      kcal: '420 kcal',
      protein: '34g protein',
      prepTime: '25 min',
      ingredients: [
        '1 salmon fillet (180g)',
        '2 cups mixed greens',
        '1 tbsp olive oil',
        '1/2 lemon, juiced',
      ],
      steps: [
        '1. Preheat oven to 200°C.',
        '2. Season salmon and bake for 15 minutes.',
        '3. Toss greens with olive oil and lemon, serve alongside.',
      ],
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new, size: 16),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: AppColors.cardBorder),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text('Recipes', style: TextStyle(fontFamily: 'Fraunces', fontSize: 19, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  // US#61 — create a recipe not available in the app's database.
                  IconButton(
                    onPressed: () => Navigator.pushNamed(context, '/recipe-create'),
                    icon: const Icon(Icons.add, color: Colors.white, size: 18),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.green,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white, border: Border.all(color: AppColors.cardBorder),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, size: 17, color: AppColors.textMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: 'Search recipes, e.g. salmon',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 2),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white, border: Border.all(color: AppColors.cardBorder),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Expanded(child: _tabButton('Discover', 0)),
                    Expanded(child: _tabButton('My recipes', 1)),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                itemCount: _tab == 0 ? _discoverRecipes.length : _myRecipes.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final recipe = _tab == 0 ? _discoverRecipes[i] : _myRecipes[i];
                  return _recipeTile(context, recipe);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton(String label, int index) {
    final selected = _tab == index;
    return GestureDetector(
      onTap: () => setState(() => _tab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.green : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.textSecondary,
        )),
      ),
    );
  }

  Widget _recipeTile(BuildContext context, Recipe recipe) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/recipe-detail', arguments: recipe),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white, border: Border.all(color: AppColors.cardBorder),
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(height: 110, color: AppColors.chipBg),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(recipe.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      Text(recipe.kcal, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${recipe.protein} · ${recipe.prepTime}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
