import 'package:habisin_mobile/shared/models/recipe.dart';

enum MealSlot {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner');

  const MealSlot(this.label);
  final String label;
}

/// Days are indexed from Monday (0) to Sunday (6).
class WeeklyPlan {
  WeeklyPlan({this.shoppingIngredients});

  // A missing list means the server has not compared this week with the fridge.
  final List<String>? shoppingIngredients;

  factory WeeklyPlan.fromJson(Map<String, dynamic> json) {
    final recipes = json['recipes'];
    final days = json['meals'];
    if (recipes is! List || days is! Map<String, dynamic>) {
      throw const FormatException('Weekly plan is incomplete.');
    }

    final byId = <String, MealRecipe>{};
    for (final item in recipes) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid weekly recipe format.');
      }
      final recipe = MealRecipe.fromJson(item);
      byId[recipe.id] = recipe;
    }

    final shopping = json['shopping_ingredients'];
    if (shopping != null &&
        (shopping is! List || shopping.any((item) => item is! String))) {
      throw const FormatException('Invalid weekly shopping list.');
    }
    final plan = WeeklyPlan(
      shoppingIngredients: shopping == null
          ? null
          : List<String>.unmodifiable(shopping as List),
    );
    for (final entry in days.entries) {
      final day = int.tryParse(entry.key);
      final slots = entry.value;
      if (day == null || day < 0 || day > 6 || slots is! Map<String, dynamic>) {
        throw const FormatException('Invalid plan day format.');
      }
      for (final entry in slots.entries) {
        final slot = MealSlot.values.asNameMap()[entry.key];
        final recipe = byId[entry.value];
        if (slot == null || recipe == null) {
          throw const FormatException(
            'Menu refers to an unavailable slot or recipe.',
          );
        }
        plan.assign(day, slot, recipe);
      }
    }
    return plan;
  }

  final _days = List.generate(7, (_) => <MealSlot, MealRecipe>{});

  MealRecipe? mealFor(int day, MealSlot slot) => _days[day][slot];

  void assign(int day, MealSlot slot, MealRecipe recipe) {
    _days[day][slot] = recipe;
  }

  void remove(int day, MealSlot slot) {
    _days[day].remove(slot);
  }

  int countFor(int day) => _days[day].length;

  int get total => _days.fold(0, (count, meals) => count + meals.length);

  List<String> get ingredients {
    final needed = <String, String>{};
    for (final meals in _days) {
      for (final recipe in meals.values) {
        for (final ingredient in recipe.ingredients) {
          needed.putIfAbsent(ingredient.toLowerCase(), () => ingredient);
        }
      }
    }
    return needed.values.toList();
  }
}
