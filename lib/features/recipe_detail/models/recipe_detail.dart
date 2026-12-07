import 'package:json_annotation/json_annotation.dart';

part 'recipe_detail.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class RecipeDetail {
  const RecipeDetail({
    required this.id,
    required this.name,
    required this.image,
    required this.ingredientMeasures,
    required this.instructions,
    this.fridge,
  });

  factory RecipeDetail.fromJson(Map<String, dynamic> json) =>
      _$RecipeDetailFromJson(json);

  final String id;
  final String name;
  final String image;
  final List<IngredientMeasure> ingredientMeasures;
  final List<String> instructions;
  final FridgeComparison? fridge;

  bool isMissing(String ingredient) =>
      fridge?.missing.contains(ingredient) ?? false;
}

@JsonSerializable(createToJson: false)
class IngredientMeasure {
  const IngredientMeasure({required this.name, required this.measure});

  factory IngredientMeasure.fromJson(Map<String, dynamic> json) =>
      _$IngredientMeasureFromJson(json);

  final String name;
  final String measure;
}

@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class FridgeComparison {
  const FridgeComparison({
    required this.missing,
    required this.availableCount,
    required this.total,
    required this.complete,
  });

  factory FridgeComparison.fromJson(Map<String, dynamic> json) =>
      _$FridgeComparisonFromJson(json);

  final List<String> missing;
  final int availableCount;
  final int total;
  final bool complete;
}
