/// Status separating planned/saved meals from cooked meal history.
enum SavedMealStatus {
  saved,
  history;

  static SavedMealStatus fromApi(String? raw) {
    if (raw != null && raw.toUpperCase() == 'HISTORY') {
      return SavedMealStatus.history;
    }
    return SavedMealStatus.saved;
  }

  String toApi() => this == SavedMealStatus.history ? 'HISTORY' : 'SAVED';
}

/// Data model aligned 1:1 with Django REST Framework `SavedMealSerializer`.
class SavedMeal {
  final int id;
  final int? recipeId;
  final String recipeName;
  final String imageUrl;
  final int cookingTimeMinutes;
  final int portionsSaved;
  final double ingredientsSavedKg;
  final int proteinGrams;
  final int caloriesKcal;
  final String ingredients;
  final String notes;
  final SavedMealStatus status;
  final bool isFavorite;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SavedMeal({
    required this.id,
    this.recipeId,
    required this.recipeName,
    this.imageUrl = '',
    this.cookingTimeMinutes = 30,
    this.portionsSaved = 1,
    this.ingredientsSavedKg = 0.2,
    this.proteinGrams = 10,
    this.caloriesKcal = 300,
    this.ingredients = '',
    this.notes = '',
    this.status = SavedMealStatus.saved,
    this.isFavorite = false,
    this.createdAt,
    this.updatedAt,
  });

  factory SavedMeal.fromJson(Map<String, dynamic> json) {
    return SavedMeal(
      id: (json['id'] as num?)?.toInt() ?? 0,
      recipeId: (json['recipe_id'] as num?)?.toInt(),
      recipeName: (json['recipe_name'] as String?) ?? '',
      imageUrl: (json['image_url'] as String?) ?? (json['image'] as String?) ?? '',
      cookingTimeMinutes:
          (json['cooking_time_minutes'] as num?)?.toInt() ?? 30,
      portionsSaved: (json['portions_saved'] as num?)?.toInt() ?? 1,
      ingredientsSavedKg:
          (json['ingredients_saved_kg'] as num?)?.toDouble() ?? 0.2,
      proteinGrams: (json['protein_grams'] as num?)?.toInt() ?? 0,
      caloriesKcal: (json['calories_kcal'] as num?)?.toInt() ?? 0,
      ingredients: (json['ingredients'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      status: SavedMealStatus.fromApi(json['status'] as String?),
      isFavorite: (json['is_favorite'] as bool?) ?? false,
      createdAt: _parseDateTime(json['created_at']),
      updatedAt: _parseDateTime(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'recipe_id': recipeId,
      'recipe_name': recipeName,
      'image_url': imageUrl,
      'cooking_time_minutes': cookingTimeMinutes,
      'portions_saved': portionsSaved,
      'ingredients_saved_kg': ingredientsSavedKg,
      'protein_grams': proteinGrams,
      'calories_kcal': caloriesKcal,
      'ingredients': ingredients,
      'notes': notes,
      'status': status.toApi(),
      'is_favorite': isFavorite,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  SavedMeal copyWith({
    int? id,
    int? recipeId,
    String? recipeName,
    String? imageUrl,
    int? cookingTimeMinutes,
    int? portionsSaved,
    double? ingredientsSavedKg,
    int? proteinGrams,
    int? caloriesKcal,
    String? ingredients,
    String? notes,
    SavedMealStatus? status,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavedMeal(
      id: id ?? this.id,
      recipeId: recipeId ?? this.recipeId,
      recipeName: recipeName ?? this.recipeName,
      imageUrl: imageUrl ?? this.imageUrl,
      cookingTimeMinutes: cookingTimeMinutes ?? this.cookingTimeMinutes,
      portionsSaved: portionsSaved ?? this.portionsSaved,
      ingredientsSavedKg: ingredientsSavedKg ?? this.ingredientsSavedKg,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      caloriesKcal: caloriesKcal ?? this.caloriesKcal,
      ingredients: ingredients ?? this.ingredients,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

/// Aggregated food-waste impact metrics aligned with `SavedMealsMetricsSerializer`.
class SavedMealsMetrics {
  final int totalPortions;
  final double totalWeight;
  final int recipesFinished;
  final int totalProtein;
  final int totalCalories;

  const SavedMealsMetrics({
    required this.totalPortions,
    required this.totalWeight,
    required this.recipesFinished,
    required this.totalProtein,
    required this.totalCalories,
  });

  const SavedMealsMetrics.empty()
      : totalPortions = 0,
        totalWeight = 0.0,
        recipesFinished = 0,
        totalProtein = 0,
        totalCalories = 0;

  factory SavedMealsMetrics.fromJson(Map<String, dynamic> json) {
    return SavedMealsMetrics(
      totalPortions: (json['total_portions'] as num?)?.toInt() ?? 0,
      totalWeight: (json['total_weight'] as num?)?.toDouble() ?? 0.0,
      recipesFinished: (json['recipes_finished'] as num?)?.toInt() ?? 0,
      totalProtein: (json['total_protein'] as num?)?.toInt() ?? 0,
      totalCalories: (json['total_calories'] as num?)?.toInt() ?? 0,
    );
  }

  factory SavedMealsMetrics.fromHistoryMeals(List<SavedMeal> historyMeals) {
    var portions = 0;
    var weight = 0.0;
    var protein = 0;
    var calories = 0;

    for (final meal in historyMeals) {
      portions += meal.portionsSaved;
      weight += meal.ingredientsSavedKg;
      protein += meal.proteinGrams;
      calories += meal.caloriesKcal;
    }

    return SavedMealsMetrics(
      totalPortions: portions,
      totalWeight: double.parse(weight.toStringAsFixed(1)),
      recipesFinished: historyMeals.length,
      totalProtein: protein,
      totalCalories: calories,
    );
  }
}

/// Combined response payload aligned with `/saved-meals/api/overview/`.
class SavedMealsOverview {
  final List<SavedMeal> savedMeals;
  final List<SavedMeal> historyMeals;
  final SavedMealsMetrics metrics;

  const SavedMealsOverview({
    required this.savedMeals,
    required this.historyMeals,
    required this.metrics,
  });

  factory SavedMealsOverview.fromJson(Map<String, dynamic> json) {
    final rawSaved = (json['saved_meals'] as List<dynamic>?) ?? const [];
    final rawHistory = (json['history_meals'] as List<dynamic>?) ?? const [];
    final rawMetrics =
        (json['metrics'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

    return SavedMealsOverview(
      savedMeals: rawSaved
          .whereType<Map<String, dynamic>>()
          .map(SavedMeal.fromJson)
          .toList(),
      historyMeals: rawHistory
          .whereType<Map<String, dynamic>>()
          .map(SavedMeal.fromJson)
          .toList(),
      metrics: SavedMealsMetrics.fromJson(rawMetrics),
    );
  }
}

const _indonesianMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats weight in kg (e.g. `1.3 kg`).
String formatWeightKg(double kg) {
  return '${kg.toStringAsFixed(1)} kg';
}

/// Formats a date as `6 Dec 2026`.
String formatCookedDate(DateTime? date) {
  if (date == null) return '-';
  final local = date.toLocal();
  return '${local.day} ${_indonesianMonths[local.month - 1]} ${local.year}';
}

/// Formats a short date as `6 Dec`.
String formatShortCookedDate(DateTime? date) {
  if (date == null) return '-';
  final local = date.toLocal();
  return '${local.day} ${_indonesianMonths[local.month - 1]}';
}

/// Sample data aligned with the Figma design and DRF schema.
abstract final class SavedMealsSampleData {
  static List<SavedMeal> initialSavedMeals() => [
        const SavedMeal(
          id: 1,
          recipeId: 52772,
          recipeName: 'Honey Grilled Chicken',
          imageUrl: 'assets/meals/fried-rice.png',
          cookingTimeMinutes: 40,
          portionsSaved: 3,
          ingredientsSavedKg: 0.6,
          proteinGrams: 34,
          caloriesKcal: 420,
          ingredients: 'Chicken, Honey, Water',
          status: SavedMealStatus.saved,
        ),
        const SavedMeal(
          id: 2,
          recipeName: 'Chicken Carrot Potato Soup',
          imageUrl: 'assets/meals/soup.png',
          cookingTimeMinutes: 30,
          portionsSaved: 4,
          ingredientsSavedKg: 0.8,
          proteinGrams: 24,
          caloriesKcal: 280,
          ingredients: 'Chicken, Carrot, Potato',
          status: SavedMealStatus.saved,
        ),
        const SavedMeal(
          id: 3,
          recipeName: 'Spinach Cheese Omelet',
          imageUrl: 'assets/meals/omelet.png',
          cookingTimeMinutes: 15,
          portionsSaved: 1,
          ingredientsSavedKg: 0.2,
          proteinGrams: 18,
          caloriesKcal: 250,
          ingredients: 'Egg, Spinach, Cheese',
          status: SavedMealStatus.saved,
        ),
      ];

  static List<SavedMeal> initialHistoryMeals() => [
        SavedMeal(
          id: 101,
          recipeId: 52874,
          recipeName: 'Honey Grilled Chicken',
          imageUrl: 'assets/meals/fried-rice.png',
          cookingTimeMinutes: 40,
          portionsSaved: 3,
          ingredientsSavedKg: 0.6,
          proteinGrams: 34,
          caloriesKcal: 420,
          ingredients: 'Chicken, Honey, Water',
          notes: 'So good, will make it again!',
          status: SavedMealStatus.history,
          isFavorite: true,
          updatedAt: DateTime(2026, 12, 6),
        ),
        SavedMeal(
          id: 102,
          recipeName: 'Chicken Carrot Potato Soup',
          imageUrl: 'assets/meals/soup.png',
          cookingTimeMinutes: 30,
          portionsSaved: 3,
          ingredientsSavedKg: 0.5,
          proteinGrams: 24,
          caloriesKcal: 280,
          ingredients: 'Chicken, Carrot, Potato',
          notes: 'Tastes great when eaten cold.',
          status: SavedMealStatus.history,
          updatedAt: DateTime(2026, 12, 4),
        ),
        SavedMeal(
          id: 103,
          recipeName: 'Spinach Cheese Omelet',
          imageUrl: 'assets/meals/omelet.png',
          cookingTimeMinutes: 15,
          portionsSaved: 1,
          ingredientsSavedKg: 0.2,
          proteinGrams: 18,
          caloriesKcal: 250,
          ingredients: 'Egg, Spinach, Cheese',
          notes: 'Quick to make for breakfast.',
          status: SavedMealStatus.history,
          updatedAt: DateTime(2026, 12, 2),
        ),
      ];
}
