import 'package:flutter/material.dart';

import '../models/saved_meal.dart';
import '../widgets/saved_meals_tab_switcher.dart';
import 'saved_meals_page.dart';

/// Convenience entry point opening `SavedMealsPage` directly on the `Riwayat` tab.
class HistoryPage extends StatelessWidget {
  final VoidCallback? onOpenSaved;
  final List<SavedMeal>? initialSavedMeals;
  final List<SavedMeal>? initialHistoryMeals;

  const HistoryPage({
    super.key,
    this.onOpenSaved,
    this.initialSavedMeals,
    this.initialHistoryMeals,
  });

  @override
  Widget build(BuildContext context) {
    return SavedMealsPage(
      initialTab: SavedMealsTab.history,
      onOpenSaved: onOpenSaved,
      initialSavedMeals: initialSavedMeals,
      initialHistoryMeals: initialHistoryMeals,
    );
  }
}
