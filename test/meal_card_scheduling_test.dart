import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/features/planner/widgets/meal_card.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

void main() {
  const recipe = MealRecipe(
    id: 'mealdb:52772',
    name: 'Teriyaki Chicken Casserole',
    ingredients: ['Chicken'],
  );

  Future<void> showCard(
    WidgetTester tester, {
    MealRecipe? current,
    bool scheduling = false,
    VoidCallback? onChoose,
    VoidCallback? onRemove,
  }) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MealCard(
              slot: MealSlot.lunch,
              recipe: current,
              scheduling: scheduling,
              onChoose: onChoose,
              onRemove: onRemove,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('an empty scheduling slot offers to place the selected recipe', (
    tester,
  ) async {
    var choices = 0;
    await showCard(tester, scheduling: true, onChoose: () => choices++);
    expect(find.text('Jadwalkan di sini'), findsOneWidget);
    await tester.tap(find.byTooltip('Jadwalkan Makan siang'));
    expect(choices, 1);
  });

  testWidgets('replacing a meal names the current recipe and hides removal', (
    tester,
  ) async {
    var choices = 0;
    await showCard(
      tester,
      current: recipe,
      scheduling: true,
      onChoose: () => choices++,
    );
    expect(find.text(recipe.name), findsOneWidget);
    expect(find.text('Ganti dengan resep ini'), findsOneWidget);
    expect(find.byTooltip('Hapus Makan siang'), findsNothing);
    await tester.tap(find.byTooltip('Ganti Makan siang'));
    expect(choices, 1);
  });

  testWidgets('a busy slot cannot schedule or replace a meal', (tester) async {
    await showCard(tester, scheduling: true);
    expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);
    await showCard(tester, current: recipe, scheduling: true);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );
  });

  testWidgets('ordinary planning still offers choose and remove', (
    tester,
  ) async {
    var choices = 0;
    var removals = 0;
    await showCard(
      tester,
      current: recipe,
      onChoose: () => choices++,
      onRemove: () => removals++,
    );
    await tester.tap(find.byTooltip('Ganti Makan siang'));
    await tester.tap(find.byTooltip('Hapus Makan siang'));
    expect(choices, 1);
    expect(removals, 1);
  });
}
