import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/planner/screens/recipe_picker.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

void main() {
  const picker = MaterialApp(
    home: RecipePicker(
      recipes: sampleRecipes,
      dayLabel: 'Monday',
      slotLabel: 'Breakfast',
    ),
  );
  const delay = Duration(milliseconds: 180);

  testWidgets('closing a selected slot sheet leaves the slot untouched', (
    tester,
  ) async {
    MealRecipe? result;
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await RecipePicker.showForSlot(
                context,
                recipes: sampleRecipes,
                dayLabel: 'Min, 6 Des',
                slotLabel: 'Dinner',
              );
              closed = true;
            },
            child: const Text('Buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(find.text('Dinner · Min, 6 Des'), findsOneWidget);
    final action = find.widgetWithText(
      FilledButton,
      'Add to dinner',
    );
    expect(tester.widget<FilledButton>(action).onPressed, isNull);
    await tester.tap(find.text(sampleRecipes.first.name));
    await tester.pump();
    expect(tester.widget<FilledButton>(action).onPressed, isNotNull);
    await tester.tap(find.byTooltip('Close recipe picker'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('waits for the last search before filtering by ingredients', (
    tester,
  ) async {
    await tester.pumpWidget(picker);
    final input = find.byType(TextField);
    await tester.enterText(input, 'spinach');
    await tester.pump(const Duration(milliseconds: 120));
    await tester.enterText(input, 'carrot');
    await tester.pump(const Duration(milliseconds: 179));
    expect(find.text('Spinach Cheese Omelet'), findsOneWidget);
    expect(find.text('Chicken Carrot Potato Soup'), findsOneWidget);
    expect(find.textContaining('recipes found'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Spinach Cheese Omelet'), findsNothing);
    expect(find.text('Chicken Carrot Potato Soup'), findsOneWidget);
    expect(find.text('2 recipes found'), findsOneWidget);
  });

  testWidgets('clear restores all recipes and cancels a pending search', (
    tester,
  ) async {
    await tester.pumpWidget(picker);
    final input = find.byType(TextField);
    await tester.enterText(input, 'spinach');
    await tester.pump(delay);
    expect(find.text('Chicken Carrot Potato Soup'), findsNothing);
    await tester.enterText(input, 'carrot');
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('Chicken Carrot Potato Soup'), findsOneWidget);
    expect(find.text('Spinach Cheese Omelet'), findsOneWidget);
    await tester.pump(delay);
    expect(find.text('Spinach Cheese Omelet'), findsOneWidget);
    expect(find.textContaining('recipes found'), findsNothing);
  });

  testWidgets('closing the picker cancels a pending filter', (tester) async {
    await tester.pumpWidget(picker);
    await tester.enterText(find.byType(TextField), 'carrot');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(delay);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'catalog can search and read ingredients without selecting a meal',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RecipePicker.catalog(recipes: sampleRecipes)),
      );
      expect(find.text('Recipe catalog'), findsOneWidget);
      expect(find.byIcon(Icons.add_circle_outline), findsNothing);
      await tester.enterText(find.byType(TextField), 'spinach');
      await tester.pump(delay);
      await tester.tap(find.text('Spinach Cheese Omelet'));
      await tester.pumpAndSettle();
      expect(find.text('egg, spinach, cheese'), findsOneWidget);
      expect(find.text('Chicken Carrot Potato Soup'), findsNothing);
      expect(find.text('Recipe catalog'), findsOneWidget);
    },
  );
}
