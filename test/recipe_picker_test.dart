import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/planner/screens/recipe_picker.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

void main() {
  const picker = MaterialApp(
    home: RecipePicker(
      recipes: sampleRecipes,
      dayLabel: 'Senin',
      slotLabel: 'Sarapan',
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
                slotLabel: 'Makan malam',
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
    expect(find.text('Makan malam · Min, 6 Des'), findsOneWidget);
    final action = find.widgetWithText(
      FilledButton,
      'Tambahkan ke makan malam',
    );
    expect(tester.widget<FilledButton>(action).onPressed, isNull);
    await tester.tap(find.text(sampleRecipes.first.name));
    await tester.pump();
    expect(tester.widget<FilledButton>(action).onPressed, isNotNull);
    await tester.tap(find.byTooltip('Tutup pilihan resep'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('waits for the last search before filtering by ingredients', (
    tester,
  ) async {
    await tester.pumpWidget(picker);
    final input = find.byType(TextField);
    await tester.enterText(input, 'bayam');
    await tester.pump(const Duration(milliseconds: 120));
    await tester.enterText(input, 'wortel');
    await tester.pump(const Duration(milliseconds: 179));
    expect(find.text('Omelet Bayam Keju'), findsOneWidget);
    expect(find.text('Sup Ayam Wortel Kentang'), findsOneWidget);
    expect(find.textContaining('resep ditemukan'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('Omelet Bayam Keju'), findsNothing);
    expect(find.text('Sup Ayam Wortel Kentang'), findsOneWidget);
    expect(find.text('2 resep ditemukan'), findsOneWidget);
  });

  testWidgets('clear restores all recipes and cancels a pending search', (
    tester,
  ) async {
    await tester.pumpWidget(picker);
    final input = find.byType(TextField);
    await tester.enterText(input, 'bayam');
    await tester.pump(delay);
    expect(find.text('Sup Ayam Wortel Kentang'), findsNothing);
    await tester.enterText(input, 'wortel');
    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pump();
    expect(find.text('Sup Ayam Wortel Kentang'), findsOneWidget);
    expect(find.text('Omelet Bayam Keju'), findsOneWidget);
    await tester.pump(delay);
    expect(find.text('Omelet Bayam Keju'), findsOneWidget);
    expect(find.textContaining('resep ditemukan'), findsNothing);
  });

  testWidgets('closing the picker cancels a pending filter', (tester) async {
    await tester.pumpWidget(picker);
    await tester.enterText(find.byType(TextField), 'wortel');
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
      expect(find.text('Katalog resep'), findsOneWidget);
      expect(find.byIcon(Icons.add_circle_outline), findsNothing);
      await tester.enterText(find.byType(TextField), 'bayam');
      await tester.pump(delay);
      await tester.tap(find.text('Omelet Bayam Keju'));
      await tester.pumpAndSettle();
      expect(find.text('telur, bayam, keju'), findsOneWidget);
      expect(find.text('Sup Ayam Wortel Kentang'), findsNothing);
      expect(find.text('Katalog resep'), findsOneWidget);
    },
  );
}
