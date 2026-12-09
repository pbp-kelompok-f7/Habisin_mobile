import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/bookmarks/screens/bookmarks_screen.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/recipe_detail/screens/recipe_detail_screen.dart';
import 'package:habisin_mobile/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() => AuthService.instance.token = null);

  Future<void> openBookmarks(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Bookmarks'),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Guests only see the Semua category', (tester) async {
    await openBookmarks(tester);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Ready to cook'), findsNothing);
    expect(find.text('New'), findsNothing);
  });

  testWidgets('tapping a bookmarked recipe opens its detail page', (
    tester,
  ) async {
    final requested = <String>[];
    final api = DiscoveryApi(
      baseUrl: 'https://habisin.test',
      client: MockClient((request) async {
        requested.add(request.url.path);
        return http.Response('{}', 404);
      }),
    );
    AuthService.instance.token = 'test-token';
    await tester.binding.setSurfaceSize(const Size(430, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: BookmarksScreen(store: BookmarksStore.sample(), api: api),
      ),
    );

    await tester.tap(find.text('Chicken Carrot Potato Soup'));
    await tester.pumpAndSettle();

    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(requested, ['/api/discovery/recipes/soup/']);
  });

  test('category names must be filled, short and unique', () async {
    final store = BookmarksStore.sample();
    final breakfast = store.categories[1];

    expect(store.validateName('   '), isNotNull);
    expect(store.validateName('x' * 41), isNotNull);
    expect(store.validateName('breakfast'), isNotNull);
    expect(store.validateName(' Breakfast ', editing: breakfast), isNull);
    expect(store.validateName('Dinner'), isNull);

    final dinner = await store.create('  Dinner ');
    expect(dinner.name, 'Dinner');
    await store.rename(dinner, 'Camilan');
    expect(store.categories.last.name, 'Camilan');
    await store.delete(dinner);
    expect(store.categories.map((c) => c.name), isNot(contains('Camilan')));
  });

  testWidgets('Manage bookmark categories and recipes from the Bookmarks tab', (
    tester,
  ) async {
    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    AuthService.instance.token = 'test-token';
    await tester.binding.setSurfaceSize(const Size(430, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: BookmarksScreen(store: BookmarksStore.sample())),
    );
    expect(find.text('2 saved recipes'), findsOneWidget);
    expect(find.text('Chicken Carrot Potato Soup'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'rice');
    await tester.pumpAndSettle();
    expect(find.text('Chicken Carrot Potato Soup'), findsNothing);
    expect(find.text('Leftover Veggie Fried Rice'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'durian');
    await tester.pumpAndSettle();
    expect(find.text('No matching recipes.'), findsOneWidget);
    await tap(find.text('Show all recipes'));

    await tap(
      find.byTooltip('Remove Chicken Carrot Potato Soup from Ready to cook'),
    );
    expect(find.text('1 saved recipe'), findsOneWidget);
    await tap(find.text('Undo'));
    expect(find.text('2 saved recipes'), findsOneWidget);

    await tap(find.text('Breakfast'));
    expect(find.text('Spinach Cheese Omelet'), findsOneWidget);
    expect(find.text('Chicken Carrot Potato Soup'), findsNothing);

    await tap(find.text('New'));
    await tester.enterText(find.byType(TextField).last, 'breakfast');
    await tap(find.text('Save'));
    expect(find.text('Category "breakfast" already exists.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Camilan');
    await tap(find.text('Save'));
    expect(find.text('No recipes in this category yet.'), findsOneWidget);

    await tap(find.byTooltip('Rename category'));
    await tester.enterText(find.byType(TextField).last, 'Camilan sore');
    await tap(find.text('Save'));
    expect(find.text('Camilan sore'), findsWidgets);

    await tap(find.byTooltip('Delete category'));
    await tap(find.widgetWithText(FilledButton, 'Delete'));
    expect(find.text('Camilan sore'), findsNothing);
    expect(find.text('2 saved recipes'), findsOneWidget);
  });
}
