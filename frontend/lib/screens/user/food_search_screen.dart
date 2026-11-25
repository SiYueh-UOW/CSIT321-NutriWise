
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/user_bottom_nav.dart';
import '../../widgets/app_widgets.dart';
import 'log_food_screen.dart';

/// Search food, view favourites and add food to the diary.
class FoodSearchScreen extends StatefulWidget {
  const FoodSearchScreen({super.key});

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  final _controller = TextEditingController();

  String _query = '';
  bool _favOnly = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final results = state.searchFoods(
      _query,
      favouritesOnly: _favOnly,
    );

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
                    'FOOD TRACKING',
                    style: AppTextStyles.label,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add Food',
                    style: AppTextStyles.heading.copyWith(
                      fontSize: 25,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Find food and record your daily intake.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // SEARCH AND FILTER
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
              child: TextField(
                controller: _controller,
                onChanged: (value) {
                  setState(() => _query = value);
                },
                decoration: InputDecoration(
                  hintText: 'Search foods (e.g. salmon)',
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
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
              child: Row(
                children: [
                  FilterChip(
                    avatar: const Icon(
                      Icons.star,
                      size: 16,
                      color: AppColors.orange,
                    ),
                    label: const Text('Favourites'),
                    selected: _favOnly,
                    selectedColor: AppColors.chipBg,
                    onSelected: (value) {
                      setState(() => _favOnly = value);
                    },
                  ),
                  const Spacer(),
                  Text(
                    '${results.length} foods found',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),

            // FOOD RESULTS
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 46,
                              color: AppColors.greenDark,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _favOnly
                                  ? 'No favourites yet'
                                  : 'No foods found',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _favOnly
                                  ? 'Tap the star on a food to save it here.'
                                  : 'Try another search or enter your food manually.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  '/manual-entry',
                                );
                              },
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Enter food manually'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                      itemCount: results.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        // MANUAL ENTRY ACTION
                        if (index == results.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  '/manual-entry',
                                );
                              },
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                "Can't find it? Enter manually",
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.green,
                                side: const BorderSide(
                                  color: AppColors.cardBorder,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          );
                        }

                        final food = results[index];

                        final allergyMatches = food.allergens
                            .intersection(state.goals.allergies);

                        final isFavourite =
                            state.favouriteFoodIds.contains(food.id);

                        return AppCard(
                          padding: const EdgeInsets.fromLTRB(
                            14,
                            12,
                            4,
                            12,
                          ),
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              '/log-food',
                              arguments: LogFoodArgs(food: food),
                            );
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
                                  Icons.restaurant_outlined,
                                  color: AppColors.greenDark,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      food.name,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${food.kcal.toStringAsFixed(0)} kcal'
                                      ' · '
                                      '${food.protein.toStringAsFixed(1)} g protein'
                                      ' per 100 g',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    if (allergyMatches.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.warning_amber_rounded,
                                            size: 14,
                                            color: AppColors.orange,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'Contains ${allergyMatches.join(', ')}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: AppColors.orange,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              IconButton(
                                tooltip: isFavourite
                                    ? 'Remove favourite'
                                    : 'Add favourite',
                                icon: Icon(
                                  isFavourite
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: isFavourite
                                      ? AppColors.orange
                                      : AppColors.textMuted,
                                ),
                                onPressed: () {
                                  context
                                      .read<AppState>()
                                      .toggleFavouriteFood(food.id);
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),

            // FIXED BOTTOM NAVIGATION
            const UserBottomNav(currentIndex: 2),
          ],
        ),
      ),
    );
  }
}
