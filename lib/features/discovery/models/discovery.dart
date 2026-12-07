import 'package:habisin_mobile/shared/models/recipe.dart';

enum MealType {
  breakfast('Sarapan'),
  lunch('Makan Siang'),
  dinner('Makan Malam'),
  snack('Camilan');

  const MealType(this.label);
  final String label;
}

enum DiscoverySort {
  bestMatch('Paling cocok'),
  quickest('Tercepat'),
  fewestMissing('Bahan kurang paling sedikit');

  const DiscoverySort(this.label);
  final String label;
}

class DiscoveryRecipe {
  const DiscoveryRecipe({
    required this.recipe,
    required this.servings,
    required this.mealType,
  });

  final MealRecipe recipe;
  final int servings;
  final MealType mealType;
}

class FridgeIngredient {
  FridgeIngredient(this.name, {this.daysLeft});

  final String name;
  final int? daysLeft;

  bool get expiringSoon => daysLeft != null && daysLeft! <= 3;
}

class RecipeMatch {
  const RecipeMatch(this.entry, this.missing);

  final DiscoveryRecipe entry;
  final List<String> missing;

  MealRecipe get recipe => entry.recipe;
  int get total => recipe.ingredients.length;
  int get have => total - missing.length;
  bool get complete => missing.isEmpty;
}

List<RecipeMatch> discoverRecipes(
  List<DiscoveryRecipe> recipes, {
  required List<FridgeIngredient> fridge,
  required Set<String> selected,
  String query = '',
  MealType? mealType,
  DiscoverySort sort = DiscoverySort.bestMatch,
}) {
  final inFridge = {for (final item in fridge) item.name.toLowerCase()};
  final picked = {for (final name in selected) name.toLowerCase()};
  final terms = query.trim().toLowerCase();

  bool keep(DiscoveryRecipe entry) {
    final recipe = entry.recipe;
    if (mealType != null && entry.mealType != mealType) return false;
    if (picked.isNotEmpty && !recipe.ingredients.any(picked.contains)) {
      return false;
    }
    if (terms.isEmpty) return true;
    return [
      recipe.name,
      ...recipe.ingredients,
    ].join(' ').toLowerCase().contains(terms);
  }

  final matches = [
    for (final entry in recipes.where(keep))
      RecipeMatch(entry, [
        for (final name in entry.recipe.ingredients)
          if (!inFridge.contains(name)) name,
      ]),
  ];

  int byRatio(RecipeMatch a, RecipeMatch b) =>
      (b.have / b.total).compareTo(a.have / a.total);
  int byMissing(RecipeMatch a, RecipeMatch b) =>
      a.missing.length.compareTo(b.missing.length);
  int byMinutes(RecipeMatch a, RecipeMatch b) =>
      (a.recipe.minutes ?? 999).compareTo(b.recipe.minutes ?? 999);

  matches.sort(switch (sort) {
    DiscoverySort.bestMatch => (a, b) {
      final ratio = byRatio(a, b);
      return ratio != 0 ? ratio : byMissing(a, b);
    },
    DiscoverySort.quickest => byMinutes,
    DiscoverySort.fewestMissing => (a, b) {
      final missing = byMissing(a, b);
      return missing != 0 ? missing : byRatio(a, b);
    },
  });
  return matches;
}

List<FridgeIngredient> sampleFridge() => [
  FridgeIngredient('ayam', daysLeft: 2),
  FridgeIngredient('brokoli', daysLeft: 3),
  FridgeIngredient('wortel'),
  FridgeIngredient('kentang'),
  FridgeIngredient('paprika'),
  FridgeIngredient('bawang putih'),
  FridgeIngredient('ubi'),
  FridgeIngredient('telur', daysLeft: 5),
  FridgeIngredient('kubis brussel'),
];

const sampleDiscoveryRecipes = [
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'chicken-soup',
      name: 'Chicken, Carrot & Potato Soup',
      ingredients: ['ayam', 'wortel', 'kentang'],
      minutes: 30,
    ),
    servings: 4,
    mealType: MealType.dinner,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'garlic-broccoli',
      name: 'Garlic Broccoli Stir-fry',
      ingredients: ['brokoli', 'bawang putih', 'ayam'],
      minutes: 15,
    ),
    servings: 2,
    mealType: MealType.lunch,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'chicken-broccoli',
      name: 'Chicken, Broccoli & Garlic Stir-fry',
      ingredients: ['ayam', 'brokoli', 'bawang putih', 'saus tiram'],
      minutes: 30,
    ),
    servings: 3,
    mealType: MealType.dinner,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'pepper-omelette',
      name: 'Yellow Pepper Omelette',
      ingredients: ['telur', 'paprika', 'bawang putih'],
      minutes: 10,
    ),
    servings: 1,
    mealType: MealType.breakfast,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'perkedel',
      name: 'Potato Perkedel',
      ingredients: ['kentang', 'telur', 'daun bawang'],
      minutes: 45,
    ),
    servings: 4,
    mealType: MealType.snack,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'capcay',
      name: 'Capcay Veggie Stir-fry',
      ingredients: ['wortel', 'brokoli', 'kembang kol'],
      minutes: 20,
    ),
    servings: 3,
    mealType: MealType.lunch,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'brussels-sprouts',
      name: 'Buttery Brussels Sprouts',
      ingredients: ['kubis brussel', 'bawang putih', 'mentega'],
      minutes: 15,
    ),
    servings: 2,
    mealType: MealType.dinner,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'sweet-potato',
      name: 'Honey Garlic Sweet Potato',
      ingredients: ['ubi', 'bawang putih', 'madu'],
      minutes: 35,
    ),
    servings: 2,
    mealType: MealType.snack,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'egg-fried-rice',
      name: 'Egg Fried Rice',
      ingredients: ['nasi', 'telur', 'bawang putih', 'wortel'],
      minutes: 20,
    ),
    servings: 2,
    mealType: MealType.breakfast,
  ),
  DiscoveryRecipe(
    recipe: MealRecipe(
      id: 'chicken-sandwich',
      name: 'Chicken Pepper Sandwich',
      ingredients: ['roti', 'ayam', 'paprika', 'mayones'],
      minutes: 10,
    ),
    servings: 2,
    mealType: MealType.lunch,
  ),
];
