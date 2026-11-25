import '../models/food.dart';

/// SAMPLE DATA ONLY (approximate values per 100 g) so the UI can be built
/// before the backend exists. Replace with a call to FastAPI later.
const sampleFoods = <Food>[
  Food(id: 'f1', name: 'Salmon, baked', kcal: 208, protein: 22, omega3: 2.2, omega6: 0.8, allergens: {'Fish'}),
  Food(id: 'f2', name: 'Chicken breast, cooked', kcal: 165, protein: 31, omega3: 0.03, omega6: 0.8),
  Food(id: 'f3', name: 'White rice, cooked', kcal: 130, protein: 2.7, omega3: 0.0, omega6: 0.03),
  Food(id: 'f4', name: 'Egg, boiled', kcal: 155, protein: 13, omega3: 0.1, omega6: 1.1, allergens: {'Eggs'}),
  Food(id: 'f5', name: 'Banana', kcal: 89, protein: 1.1, omega3: 0.03, omega6: 0.05),
  Food(id: 'f6', name: 'Oatmeal, cooked', kcal: 71, protein: 2.5, omega3: 0.01, omega6: 0.4, allergens: {'Gluten'}),
  Food(id: 'f7', name: 'Whole milk', kcal: 61, protein: 3.2, omega3: 0.07, omega6: 0.1, allergens: {'Dairy'}),
  Food(id: 'f8', name: 'Walnuts', kcal: 654, protein: 15, omega3: 9.1, omega6: 38.1, allergens: {'Tree nuts'}),
  Food(id: 'f9', name: 'Almonds', kcal: 579, protein: 21, omega3: 0.0, omega6: 12.3, allergens: {'Tree nuts'}),
  Food(id: 'f10', name: 'Avocado', kcal: 160, protein: 2, omega3: 0.1, omega6: 1.7),
  Food(id: 'f11', name: 'Tofu, firm', kcal: 76, protein: 8, omega3: 0.4, omega6: 1.2, allergens: {'Soy'}),
  Food(id: 'f12', name: 'Broccoli, steamed', kcal: 35, protein: 2.4, omega3: 0.1, omega6: 0.03),
  Food(id: 'f13', name: 'Whole wheat bread', kcal: 247, protein: 13, omega3: 0.1, omega6: 0.9, allergens: {'Gluten'}),
  Food(id: 'f14', name: 'Greek yogurt', kcal: 59, protein: 10, omega3: 0.01, omega6: 0.03, allergens: {'Dairy'}),
  Food(id: 'f15', name: 'Chia seeds', kcal: 486, protein: 17, omega3: 17.8, omega6: 5.8),
  Food(id: 'f16', name: 'Sardines, canned', kcal: 208, protein: 25, omega3: 1.4, omega6: 0.5, allergens: {'Fish'}),
  Food(id: 'f17', name: 'Peanut butter', kcal: 588, protein: 25, omega3: 0.0, omega6: 12.0, allergens: {'Peanuts'}),
  Food(id: 'f18', name: 'Apple', kcal: 52, protein: 0.3, omega3: 0.0, omega6: 0.04),
  Food(id: 'f19', name: 'Sweet potato, baked', kcal: 90, protein: 2, omega3: 0.0, omega6: 0.01),
  Food(id: 'f20', name: 'Shrimp, cooked', kcal: 99, protein: 24, omega3: 0.3, omega6: 0.03, allergens: {'Shellfish'}),
];
