import 'package:habisin_mobile/shared/models/recipe.dart';

class BookmarkCategory {
  BookmarkCategory(this.name, [List<MealRecipe>? recipes])
    : id = null,
      isDefault = false,
      recipes = recipes ?? [];

  BookmarkCategory.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String,
      isDefault = json['is_default'] as bool,
      recipes = [];

  final int? id;
  final bool isDefault;
  String name;
  final List<MealRecipe> recipes;

  bool contains(MealRecipe recipe) => recipes.any((r) => r.id == recipe.id);
}
