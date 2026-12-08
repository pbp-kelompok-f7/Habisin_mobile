import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:json_annotation/json_annotation.dart';

part 'discovery.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class DiscoveryRecipe {
  const DiscoveryRecipe({
    required this.id,
    required this.name,
    required this.image,
    required this.ingredients,
    this.missing = const [],
    this.bookmarked = false,
  });

  factory DiscoveryRecipe.fromJson(Map<String, dynamic> json) =>
      _$DiscoveryRecipeFromJson(json);

  final String id;
  final String name;
  final String image;
  final List<String> ingredients;
  final List<String> missing;
  final bool bookmarked;

  int get total => ingredients.length;
  int get have => total - missing.length;
  bool get complete => missing.isEmpty;

  MealRecipe toMealRecipe() => _asMealRecipe(id);

  MealRecipe toPlannerRecipe() => _asMealRecipe('mealdb:$id');

  MealRecipe _asMealRecipe(String recipeId) => MealRecipe(
    id: recipeId,
    name: name,
    ingredients: ingredients,
    imageUrl: image,
  );
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class RecipePage {
  const RecipePage({
    required this.page,
    required this.numPages,
    required this.count,
    required this.hasNext,
    required this.recipes,
  });

  factory RecipePage.fromJson(Map<String, dynamic> json) =>
      _$RecipePageFromJson(json);

  final int page;
  final int numPages;
  final int count;
  final bool hasNext;
  final List<DiscoveryRecipe> recipes;

  RecipePage append(RecipePage next) => RecipePage(
    page: next.page,
    numPages: next.numPages,
    count: next.count,
    hasNext: next.hasNext,
    recipes: [...recipes, ...next.recipes],
  );
}

class FridgeIngredient {
  FridgeIngredient(this.name, {this.daysLeft});

  final String name;
  final int? daysLeft;

  bool get expiringSoon => daysLeft != null && daysLeft! <= 3;
}

List<FridgeIngredient> sampleFridge() => [
  FridgeIngredient('chicken', daysLeft: 2),
  FridgeIngredient('broccoli', daysLeft: 3),
  FridgeIngredient('carrots'),
  FridgeIngredient('potatoes'),
  FridgeIngredient('red pepper'),
  FridgeIngredient('garlic'),
  FridgeIngredient('sweet potatoes'),
  FridgeIngredient('eggs', daysLeft: 5),
  FridgeIngredient('brussels sprouts'),
];
