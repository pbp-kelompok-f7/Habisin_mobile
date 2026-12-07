import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/app/main_shell.dart';
import 'package:habisin_mobile/features/home/home_screen.dart';
import 'package:habisin_mobile/features/recipe_detail/screens/recipe_detail_screen.dart';

void main() {
  test('discoverRecipes ranks complete fridge matches first', () {
    final matches = discoverRecipes(
      sampleDiscoveryRecipes,
      fridge: sampleFridge(),
      selected: {'ayam'},
    );
    expect(matches, isNotEmpty);
    expect(matches.every((m) => m.recipe.ingredients.contains('ayam')), isTrue);
    expect(matches.first.complete, isTrue);
    final partial = matches.firstWhere(
      (m) => m.recipe.id == 'chicken-broccoli',
    );
    expect(partial.have, 3);
    expect(partial.missing, ['saus tiram']);
  });

  test('discoverRecipes filters by meal type, query and sorts quickest', () {
    final quick = discoverRecipes(
      sampleDiscoveryRecipes,
      fridge: sampleFridge(),
      selected: {},
      mealType: MealType.dinner,
      sort: DiscoverySort.quickest,
    );
    expect(quick.every((m) => m.entry.mealType == MealType.dinner), isTrue);
    expect(quick.first.recipe.minutes, 15);

    final none = discoverRecipes(
      sampleDiscoveryRecipes,
      fridge: sampleFridge(),
      selected: {},
      query: 'sushi',
    );
    expect(none, isEmpty);
  });

  testWidgets(
    'Discovery page shows greeting and matches without community card',
    (tester) async {
      tester.view.physicalSize = const Size(430, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = BookmarksStore.sample();
      await tester.pumpWidget(MaterialApp(home: MyHomePage(bookmarks: store)));

      expect(find.text('Habisin'), findsOneWidget);
      expect(find.text('Selamat Datang!'), findsOneWidget);
      expect(find.text('Cocok dengan kulkasmu'), findsOneWidget);
      expect(find.text('Kelola'), findsNothing);
      expect(find.text('Saved Meals & History'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Chicken, Carrot & Potato Soup'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Chicken, Carrot & Potato Soup'), findsOneWidget);
      expect(find.text('Community Reviews'), findsNothing);
    },
  );

  testWidgets('Searching with no results shows empty state and clears', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: MyHomePage(bookmarks: BookmarksStore.sample())),
    );

    expect(find.text('Search'), findsNothing);
    await tester.enterText(find.byType(TextField), 'sushi');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Belum ada resep yang cocok'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Belum ada resep yang cocok'), findsOneWidget);

    await tester.ensureVisible(find.text('Hapus filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus filter'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada resep yang cocok'), findsNothing);
  });

  testWidgets('Saving a recipe to a category updates the bookmarks store', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = BookmarksStore.sample();
    await tester.pumpWidget(MaterialApp(home: MyHomePage(bookmarks: store)));

    final save = find.byTooltip('Simpan Chicken, Carrot & Potato Soup');
    await tester.scrollUntilVisible(
      save,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Simpan ke...'), findsOneWidget);

    await tester.tap(find.widgetWithText(CheckboxListTile, 'Sarapan'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan ke 1 daftar'));
    await tester.pumpAndSettle();

    final breakfast = store.categories.firstWhere((c) => c.name == 'Sarapan');
    expect(breakfast.recipes.map((r) => r.id), contains('chicken-soup'));
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('Ingredient chips sit in one horizontal row and turn green', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MyHomePage(
          bookmarks: BookmarksStore.sample(),
          onOpenFridge: () => opened = true,
        ),
      ),
    );

    final ayam = find.widgetWithText(FilterChip, 'Ayam · 2 hari');
    final telur = find.widgetWithText(FilterChip, 'Telur · 5 hari');
    expect(tester.getTopLeft(ayam).dy, tester.getTopLeft(telur).dy);
    expect(
      find.ancestor(of: ayam, matching: find.byType(SingleChildScrollView)),
      findsOneWidget,
    );
    expect(tester.widget<FilterChip>(ayam).selected, isTrue);
    expect(tester.widget<FilterChip>(telur).selected, isFalse);

    await tester.tap(find.text('Kelola'));
    expect(opened, isTrue);
  });

  testWidgets('First recipe card opens its detail page', (tester) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = BookmarksStore.sample();
    var openedSaved = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MyHomePage(
          bookmarks: store,
          onOpenSavedMeals: () => openedSaved = true,
        ),
      ),
    );

    final card = find.text('Chicken, Carrot & Potato Soup');
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.text('Resep'), findsOneWidget);
    expect(find.text('3 dari 3 bahan ada di kulkasmu'), findsOneWidget);
    expect(find.text('280 kkal'), findsOneWidget);
    expect(find.text('500 g'), findsOneWidget);
    expect(find.text('Bahan'), findsOneWidget);

    await tester.tap(find.text('Masak resep ini'));
    await tester.pumpAndSettle();
    expect(find.text('Lihat di Tersimpan'), findsOneWidget);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(find.text('Masak resep ini'), findsOneWidget);

    await tester.tap(find.byTooltip('Simpan ke daftar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Sarapan'));
    await tester.pump();
    await tester.tap(find.text('Simpan ke 1 daftar'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark), findsOneWidget);

    await tester.tap(find.text('Masak resep ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat di Tersimpan'));
    await tester.pumpAndSettle();
    expect(openedSaved, isTrue);
    expect(find.byType(RecipeDetailScreen), findsNothing);
  });

  testWidgets('Recipe cards without details are not tappable', (tester) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: MyHomePage(bookmarks: BookmarksStore.sample())),
    );

    final card = find.text('Garlic Broccoli Stir-fry');
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(RecipeDetailScreen), findsNothing);
  });

  testWidgets('Recipe detail hides the bottom navbar and its buttons go back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: MainShell()));

    final card = find.text('Chicken, Carrot & Potato Soup');
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);

    await tester.tap(find.text('Rencanakan'));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeDetailScreen), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 3);
  });
}
