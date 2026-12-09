import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/home/home_screen.dart';
import 'package:habisin_mobile/features/saved_meals/models/saved_meal.dart';
import 'package:habisin_mobile/features/saved_meals/screens/history_page.dart';
import 'package:habisin_mobile/features/saved_meals/screens/saved_meals_page.dart';
import 'package:habisin_mobile/features/saved_meals/widgets/saved_meals_tab_switcher.dart';
import 'package:habisin_mobile/main.dart';

void main() {
  group('SavedMeals DRF model parsing', () {
    test('parses SavedMealsOverview payload matching DRF serializer', () {
      final overview = SavedMealsOverview.fromJson({
        'saved_meals': [
          {
            'id': 11,
            'recipe_id': 52772,
            'recipe_name': 'Honey Grilled Chicken',
            'image_url': '',
            'cooking_time_minutes': 40,
            'portions_saved': 3,
            'ingredients_saved_kg': 0.6,
            'protein_grams': 32,
            'calories_kcal': 420,
            'ingredients': 'Chicken, Honey, Water',
            'notes': '',
            'status': 'SAVED',
            'is_favorite': false,
            'created_at': '2026-12-06T10:00:00Z',
            'updated_at': '2026-12-06T10:00:00Z',
          },
        ],
        'history_meals': [
          {
            'id': 12,
            'recipe_id': null,
            'recipe_name': 'Spinach Cheese Omelet',
            'image_url': '',
            'cooking_time_minutes': 15,
            'portions_saved': 1,
            'ingredients_saved_kg': 0.2,
            'protein_grams': 18,
            'calories_kcal': 250,
            'ingredients': 'Egg, Spinach, Cheese',
            'notes': 'Quick to make for breakfast.',
            'status': 'HISTORY',
            'is_favorite': true,
            'created_at': '2026-12-02T12:00:00Z',
            'updated_at': '2026-12-02T09:00:00Z',
          },
        ],
        'metrics': {
          'total_portions': 1,
          'total_weight': 0.2,
          'recipes_finished': 1,
          'total_protein': 18,
          'total_calories': 250,
        },
      });

      expect(overview.savedMeals, hasLength(1));
      expect(overview.savedMeals.first.recipeName, 'Honey Grilled Chicken');
      expect(overview.savedMeals.first.status, SavedMealStatus.saved);

      expect(overview.historyMeals, hasLength(1));
      expect(overview.historyMeals.first.status, SavedMealStatus.history);
      expect(overview.historyMeals.first.isFavorite, isTrue);

      expect(overview.metrics.totalPortions, 1);
      expect(overview.metrics.totalWeight, 0.2);
      expect(overview.metrics.recipesFinished, 1);
      expect(overview.metrics.totalProtein, 18);
      expect(overview.metrics.totalCalories, 250);
    });
  });

  group('SavedMealsPage and HistoryPage flows', () {
    testWidgets('renders impact metrics, tabs, search, and filters saved meals',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: SavedMealsPage()));

      expect(find.text('Saved Meals'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('1.3 kg'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Servings\nsaved'), findsOneWidget);
      expect(find.text('Food\nsaved'), findsOneWidget);
      expect(find.text('Recipes cooked'), findsOneWidget);

      expect(find.text('Honey Grilled Chicken'), findsOneWidget);
      expect(find.text('Chicken Carrot Potato Soup'), findsOneWidget);
      expect(find.text('Spinach Cheese Omelet'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Omelet');
      await tester.pumpAndSettle();

      expect(find.text('Spinach Cheese Omelet'), findsOneWidget);
      expect(find.text('Honey Grilled Chicken'), findsNothing);
    });

    testWidgets(
      'marks a saved meal as cooked via bottom sheet and updates Riwayat & metrics',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: SavedMealsPage(
              initialSavedMeals: const [
                SavedMeal(
                  id: 1,
                  recipeName: 'Honey Grilled Chicken',
                  cookingTimeMinutes: 40,
                  portionsSaved: 3,
                  ingredientsSavedKg: 0.6,
                  caloriesKcal: 420,
                  proteinGrams: 34,
                  ingredients: 'Chicken, Honey, Water',
                ),
              ],
              initialHistoryMeals: const [],
            ),
          ),
        );

        expect(find.text('0'), findsNWidgets(2));
        expect(find.text('0.0 kg'), findsOneWidget);

        await tester.tap(find.text('Mark as cooked'));
        await tester.pumpAndSettle();

        expect(find.text('Cooked Honey Grilled Chicken?'), findsOneWidget);
        expect(find.text('\u2248 0.6 kg food saved'), findsOneWidget);

        await tester.tap(find.byTooltip('Increase servings'));
        await tester.pumpAndSettle();
        expect(find.text('\u2248 0.8 kg food saved'), findsOneWidget);

        final noteField = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        );
        await tester.enterText(noteField, 'So good, will make it again!');
        await tester.pumpAndSettle();
        expect(find.text('28 / 300'), findsOneWidget);

        await tester.tap(find.text('Save to History'));
        await tester.pumpAndSettle();

        expect(find.text('4'), findsOneWidget);
        expect(find.text('0.8 kg'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        expect(find.text('No saved meals yet.'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(SavedMealsTabSwitcher),
            matching: find.text('History'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Honey Grilled Chicken'), findsOneWidget);
        expect(find.text('4 servings'), findsOneWidget);
        expect(find.text('\u201cSo good, will make it again!\u201d'),
            findsOneWidget);
      },
    );

    testWidgets(
      'edits history note and deletes with Urungkan undo restoring metrics',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: HistoryPage(
              initialHistoryMeals: [
                SavedMeal(
                  id: 101,
                  recipeName: 'Honey Grilled Chicken',
                  ingredients: 'Chicken, Honey, Water',
                  cookingTimeMinutes: 40,
                  portionsSaved: 3,
                  ingredientsSavedKg: 0.6,
                  caloriesKcal: 420,
                  proteinGrams: 34,
                  notes: 'So good, will make it again!',
                  status: SavedMealStatus.history,
                  updatedAt: DateTime(2026, 12, 6),
                ),
                SavedMeal(
                  id: 102,
                  recipeName: 'Spinach Cheese Omelet',
                  ingredients: 'Egg, Spinach, Cheese',
                  cookingTimeMinutes: 15,
                  portionsSaved: 1,
                  ingredientsSavedKg: 0.2,
                  caloriesKcal: 250,
                  proteinGrams: 18,
                  notes: 'Quick to make for breakfast.',
                  status: SavedMealStatus.history,
                  updatedAt: DateTime(2026, 12, 2),
                ),
              ],
            ),
          ),
        );

        expect(find.text('4'), findsOneWidget);
        expect(find.text('0.8 kg'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        await tester.tap(find.text('Edit notes').first);
        await tester.pumpAndSettle();

        expect(find.text('Honey Grilled Chicken \u00b7 cooked 6 Dec'),
            findsOneWidget);

        final noteField = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        );
        await tester.enterText(
          noteField,
          'Enak banget! Lain kali kurangi madu.',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save notes'));
        await tester.pumpAndSettle();

        expect(
          find.text('\u201cEnak banget! Lain kali kurangi madu.\u201d'),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Remove from History').first);
        await tester.pumpAndSettle();

        expect(find.text('Honey Grilled Chicken'), findsNothing);
        expect(find.text('0.2 kg'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(find.text('Honey Grilled Chicken'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('0.8 kg'), findsOneWidget);
      },
    );

    testWidgets('adds a new saved meal via + button',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: SavedMealsPage(
            initialSavedMeals: [],
            initialHistoryMeals: [],
          ),
        ),
      );

      await tester.tap(find.byTooltip('Add meal'));
      await tester.pumpAndSettle();

      final sheetFields = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(sheetFields.at(0), 'Leftover Veggie Fried Rice');
      await tester.enterText(sheetFields.at(1), 'Nasi, Telur, Wortel');
      await tester.tap(find.text('Save meal'));
      await tester.pumpAndSettle();

      expect(find.text('Leftover Veggie Fried Rice'), findsOneWidget);
    });
  });

  group('Navigation between Home, Saved Meals, and Riwayat', () {
    testWidgets('opens saved meals from the bottom bar and switches to history',
        (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Finder navItem(String label) => find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          );

      await tester.pumpWidget(const MyApp());
      expect(find.byType(MyHomePage), findsOneWidget);

      await tester.tap(navItem('Saved Meals'));
      await tester.pumpAndSettle();

      expect(find.byType(SavedMealsPage), findsOneWidget);
      expect(find.text('Honey Grilled Chicken'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(SavedMealsTabSwitcher),
          matching: find.text('History'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit notes'), findsWidgets);

      await tester.tap(navItem('Recipes'));
      await tester.pumpAndSettle();

      expect(find.byType(MyHomePage), findsOneWidget);
      expect(find.text('Recipes'), findsNWidgets(2));
    });
  });
}
