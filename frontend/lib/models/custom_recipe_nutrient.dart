/// An administrator-configured nutrient estimated from recipe ingredients.
/// A null amount means at least one ingredient has no measured value.
/// These are current food-catalogue estimates, not historical food-log snapshots.
class CustomRecipeNutrient {
  final int nutrientId;
  final String code;
  final String name;
  final String unit;
  final double? amount;
  final int recordedIngredients;
  final int totalIngredients;
  final bool isComplete;

  const CustomRecipeNutrient({
    required this.nutrientId,
    required this.code,
    required this.name,
    required this.unit,
    required this.amount,
    required this.recordedIngredients,
    required this.totalIngredients,
    required this.isComplete,
  });

  /// Preserve useful precision for microgram-scale nutrient amounts.
  String get amountLabel {
    if (amount == null) return 'Unknown';
    final text = amount!.toStringAsFixed(4);
    return text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }

  factory CustomRecipeNutrient.fromJson(Map<String, dynamic> json) {
    final value = json['amount'];
    return CustomRecipeNutrient(
      nutrientId: (json['nutrient_id'] as num).toInt(),
      code: json['code'] as String? ?? '',
      name: json['name'] as String? ?? 'Nutrient',
      unit: json['unit'] as String? ?? '',
      amount: value == null ? null : (value as num).toDouble(),
      recordedIngredients: (json['recorded_ingredients'] as num?)?.toInt() ?? 0,
      totalIngredients: (json['total_ingredients'] as num?)?.toInt() ?? 0,
      isComplete: json['is_complete'] == true,
    );
  }
}
