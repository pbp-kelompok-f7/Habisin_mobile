import 'package:material_ui/material_ui.dart';

import '../models/saved_meal.dart';
import '../services/saved_meals_api.dart';
import '../widgets/saved_meals_tab_switcher.dart';
import 'saved_meals_page.dart';

/// Convenience entry point opening `SavedMealsPage` directly on the `History` tab.
class HistoryPage extends StatelessWidget {
  final VoidCallback? onOpenSaved;
  final List<SavedMeal>? initialSavedMeals;
  final List<SavedMeal>? initialHistoryMeals;
  final SavedMealsApi? api;

  const HistoryPage({
    super.key,
    this.onOpenSaved,
    this.initialSavedMeals,
    this.initialHistoryMeals,
    this.api,
  });

  @override
  Widget build(BuildContext context) {
    return SavedMealsPage(
      initialTab: SavedMealsTab.history,
      onOpenSaved: onOpenSaved,
      initialSavedMeals: initialSavedMeals,
      initialHistoryMeals: initialHistoryMeals,
      api: api,
    );
  }
}
