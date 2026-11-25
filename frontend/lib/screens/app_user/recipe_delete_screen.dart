import 'package:flutter/material.dart';
import '../../theme.dart';
import '../../models/app_models.dart';

/// US#64 — delete a saved recipe, so it no longer appears in the saved list.
/// Confirmation step reached from Recipe Detail's "Delete this recipe" link.
/// Expects the [Recipe] being deleted as the route argument.
class RecipeDeleteScreen extends StatelessWidget {
  const RecipeDeleteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final recipe = ModalRoute.of(context)?.settings.arguments as Recipe?;
    final recipeName = recipe?.name ?? 'This recipe';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: const Text('Delete recipe', style: TextStyle(color: AppColors.textPrimary, fontFamily: 'Fraunces', fontSize: 17)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBEADF),
                    border: Border.all(color: const Color(0xFFF0CBAE)),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 18, color: Color(0xFF9A5A30)),
                          SizedBox(width: 8),
                          Text("This can't be undone", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF9A5A30))),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$recipeName will be permanently removed from your saved recipes. '
                        'This does not affect any food log entries that already used it.',
                        style: const TextStyle(fontSize: 13, color: Color(0xFF7A4A28), height: 1.5),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    // TODO: call backend to delete this recipe, e.g.
                    //   await ApiService.deleteRecipe(recipe!.id);
                    Navigator.popUntil(context, (route) => route.settings.name == '/recipe-search');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC35A36), foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Delete recipe', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
