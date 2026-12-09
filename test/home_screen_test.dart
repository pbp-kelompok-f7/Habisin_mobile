import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/app/main_shell.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/fridge/services/fridge_service.dart';
import 'package:habisin_mobile/features/home/home_screen.dart';
import 'package:habisin_mobile/features/recipe_detail/screens/recipe_detail_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> recipeJson(String id, String name, List<String> missing) =>
    {
      'id': id,
      'name': name,
      'image': 'https://img.test/$id.jpg',
      'ingredients': ['Soy Sauce', 'Water', 'Chicken'],
      'ingredient_count': 3,
      'missing': missing,
      'bookmarked': false,
    };

Map<String, dynamic> pageJson(
  int page,
  List<Map<String, dynamic>> recipes, {
  bool hasNext = false,
}) => {
  'query': 'chicken',
  'ingredients': <String>[],
  'page': page,
  'num_pages': hasNext ? page + 1 : page,
  'count': recipes.length,
  'has_previous': page > 1,
  'has_next': hasNext,
  'page_range': [1],
  'recipes': recipes,
};

final detailJson = {
  'id': '52772',
  'name': 'Teriyaki Chicken Casserole',
  'image': 'https://img.test/52772.jpg',
  'ingredients': ['Soy Sauce', 'Water', 'Chicken'],
  'ingredient_count': 3,
  'ingredient_measures': [
    {'name': 'Soy Sauce', 'measure': '3/4 cup'},
    {'name': 'Water', 'measure': '1/2 cup'},
    {'name': 'Chicken', 'measure': '500 g'},
  ],
  'instructions': ['Preheat oven.', 'Bake it.'],
  'fridge': {
    'available': ['Water', 'Chicken'],
    'missing': ['Soy Sauce'],
    'available_count': 2,
    'total': 3,
    'complete': false,
    'percent': 67,
  },
  'bookmarked': false,
  'in_saved_meals': false,
};

class FakeBackend {
  final requests = <http.Request>[];
  int listStatus = 200;
  int detailStatus = 200;
  bool empty = false;

  DiscoveryApi get api =>
      DiscoveryApi(client: MockClient(handle), baseUrl: 'https://habisin.test');

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final path = request.url.path;
    if (path == '/api/discovery/recipes/') {
      if (listStatus != 200) return http.Response('{}', listStatus);
      final page = request.url.queryParameters['page'];
      final body = empty
          ? pageJson(1, [])
          : page == '2'
          ? pageJson(2, [recipeJson('52773', 'Chicken Soup', [])])
          : pageJson(1, [
              recipeJson('52772', 'Teriyaki Chicken Casserole', ['Soy Sauce']),
            ], hasNext: true);
      return http.Response(jsonEncode(body), 200);
    }
    if (path == '/api/discovery/recipes/52772/') {
      if (detailStatus != 200) return http.Response('{}', detailStatus);
      return http.Response(jsonEncode(detailJson), 200);
    }
    return http.Response('{}', 404);
  }
}

class PlannerBackend {
  PlannerBackend({this.dinner, this.rejectWrite = false});

  String? dinner;
  final bool rejectWrite;
  final weekReads = <String>[];
  final writes = <http.Request>[];

  http.Response week(String monday) => http.Response(
    jsonEncode({
      'week': monday,
      'meals': {
        if (dinner != null) '2': {'dinner': 'planned:4'},
      },
      'recipes': [
        if (dinner != null)
          {
            'id': 'planned:4',
            'name': dinner,
            'ingredients': ['Chicken'],
          },
      ],
    }),
    200,
  );

  Future<http.Response> handle(http.Request request) async {
    if (request.url.path == '/api/meals-planner/recipes/') {
      // The recipe on the Discovery screen is absent from this catalog.
      return http.Response('{"recipes":[]}', 200);
    }
    if (request.url.path.startsWith('/api/comments/')) {
      return http.Response('{"comments":[]}', 200);
    }
    expectSync(request.headers['Authorization'], 'Token test-token');
    if (request.url.path == '/api/meals-planner/week/') {
      final monday = request.url.queryParameters['week']!;
      weekReads.add(monday);
      return week(monday);
    }
    expectSync(request.method, 'PUT');
    writes.add(request);
    if (rejectWrite) return http.Response('{}', 400);
    dinner = 'Teriyaki tersimpan di Django';
    return week(weekReads.last);
  }
}

void main() {
  late FakeBackend backend;

  setUp(() {
    backend = FakeBackend();
    AuthService.instance.token = 'test-token';
  });

  tearDown(() => AuthService.instance.token = null);

  Future<void> pumpHome(
    WidgetTester tester, {
    BookmarksStore? store,
    VoidCallback? onOpenFridge,
    VoidCallback? onOpenSavedMeals,
  }) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MyHomePage(
          bookmarks: store ?? BookmarksStore.sample(),
          api: backend.api,
          onOpenFridge: onOpenFridge,
          onOpenSavedMeals: onOpenSavedMeals,
        ),
      ),
    );
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  test('DiscoveryRecipe parses the API shape and counts fridge matches', () {
    final recipe = DiscoveryRecipe.fromJson(
      recipeJson('1', 'Soup', ['Water'])..remove('bookmarked'),
    );
    expect(recipe.have, 2);
    expect(recipe.total, 3);
    expect(recipe.complete, isFalse);
    expect(recipe.bookmarked, isFalse);
    expect(recipe.toMealRecipe().imageUrl, 'https://img.test/1.jpg');
  });

  testWidgets('Guests can search and only see the add ingredient button', (
    tester,
  ) async {
    AuthService.instance.token = null;
    await pumpHome(tester);

    expect(find.text('Log in to search for recipes'), findsNothing);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.widgetWithText(ActionChip, 'Add'), findsOneWidget);

    await search(tester, 'chicken');
    expect(find.text('Teriyaki Chicken Casserole'), findsOneWidget);
    expect(backend.requests.single.headers['Authorization'], isNull);
  });

  Future<void> pumpHomeWithFridge(
    WidgetTester tester,
    List<(String, String)> items, {
    VoidCallback? onOpenFridge,
  }) async {
    addTearDown(FridgeService.instance.clear);
    await http.runWithClient(
      () async {
        await pumpHome(tester, onOpenFridge: onOpenFridge);
        await tester.pumpAndSettle();
      },
      () => MockClient((request) async {
        expectSync(request.url.path, '/api/fridge/items/');
        return http.Response(
          jsonEncode([
            for (final (index, (name, place)) in items.indexed)
              {
                'id': index + 1,
                'name': name,
                'amount': '1',
                'unit': 'pcs',
                'place': place,
              },
          ]),
          200,
        );
      }),
    );
  }

  testWidgets('Ingredient chips come from the user\'s fridge', (tester) async {
    await pumpHomeWithFridge(tester, [
      ('Chicken', 'fridge'),
      ('Garlic', 'pantry'),
      ('chicken', 'freezer'),
    ]);

    expect(find.byType(FilterChip), findsNWidgets(2));
    expect(find.widgetWithText(FilterChip, 'Chicken'), findsOneWidget);
    expect(find.widgetWithText(FilterChip, 'Garlic'), findsOneWidget);

    FridgeService.instance.clear();
    await tester.pump();
    expect(find.byType(FilterChip), findsNothing);
  });

  testWidgets('Logged-in users start with a search prompt', (tester) async {
    await pumpHome(tester);
    expect(find.text('Start searching for recipes'), findsOneWidget);
    expect(backend.requests, isEmpty);
  });

  testWidgets('typing sends the latest search without pressing Enter', (
    tester,
  ) async {
    await pumpHome(tester);
    final field = find.byType(TextField);
    await tester.enterText(field, 'teri');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(field, 'teriyaki');
    await tester.pump(const Duration(milliseconds: 300));
    expect(backend.requests, isEmpty);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(backend.requests.single.url.queryParameters['q'], 'teriyaki');
    expect(find.text('Teriyaki Chicken Casserole'), findsOneWidget);

    await tester.enterText(field, '');
    await tester.pumpAndSettle();
    expect(find.text('Start searching for recipes'), findsOneWidget);
    expect(backend.requests, hasLength(1));
  });

  testWidgets(
    'the search icon submits immediately without a duplicate request',
    (tester) async {
      await pumpHome(tester);
      await tester.enterText(find.byType(TextField), 'chicken');
      await tester.tap(find.byTooltip('Search recipes'));
      await tester.pump();
      expect(backend.requests.single.url.queryParameters['q'], 'chicken');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(backend.requests, hasLength(1));
    },
  );

  testWidgets('Searching loads recipes with the token and pages further', (
    tester,
  ) async {
    await pumpHome(tester);
    await search(tester, ' chicken ');

    final request = backend.requests.single;
    expect(request.url.queryParameters, {'q': 'chicken', 'page': '1'});
    expect(request.headers['Authorization'], 'Token test-token');

    await scrollTo(tester, find.text('Teriyaki Chicken Casserole'));
    expect(find.text('2/3 in fridge'), findsOneWidget);
    expect(find.text('Missing: Soy Sauce'), findsOneWidget);

    await scrollTo(tester, find.text('Load more'));
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();

    expect(backend.requests.last.url.queryParameters['page'], '2');
    expect(find.text('Chicken Soup'), findsOneWidget);
    expect(find.text('Teriyaki Chicken Casserole'), findsOneWidget);
    expect(find.text('Load more'), findsNothing);
  });

  testWidgets('Fridge chips filter by ingredient and sit in one row', (
    tester,
  ) async {
    var opened = false;
    await pumpHomeWithFridge(tester, [
      ('Chicken', 'fridge'),
      ('Eggs', 'fridge'),
    ], onOpenFridge: () => opened = true);

    final chicken = find.widgetWithText(FilterChip, 'Chicken');
    final eggs = find.widgetWithText(FilterChip, 'Eggs');
    expect(tester.getTopLeft(chicken).dy, tester.getTopLeft(eggs).dy);
    expect(tester.widget<FilterChip>(chicken).selected, isFalse);

    await tester.tap(chicken);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chicken).selected, isTrue);
    expect(backend.requests.single.url.queryParametersAll['ingredient'], [
      'chicken',
    ]);

    await tester.tap(find.text('Manage'));
    expect(opened, isTrue);
  });

  testWidgets('Empty results show the empty state and clear filters', (
    tester,
  ) async {
    backend.empty = true;
    await pumpHome(tester);
    await search(tester, 'sushi');

    await scrollTo(tester, find.text('No matching recipes yet'));
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();

    expect(find.text('No matching recipes yet'), findsNothing);
    expect(find.text('Start searching for recipes'), findsOneWidget);
  });

  testWidgets('Server errors show a message and can be retried', (
    tester,
  ) async {
    backend.listStatus = 500;
    await pumpHome(tester);
    await search(tester, 'chicken');

    await scrollTo(tester, find.text('Failed to load recipes'));
    expect(find.textContaining('(500)'), findsOneWidget);

    backend.listStatus = 200;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(backend.requests, hasLength(2));
    await scrollTo(tester, find.text('Teriyaki Chicken Casserole'));
  });

  testWidgets('Saving a recipe to a category updates the bookmarks store', (
    tester,
  ) async {
    final store = BookmarksStore.sample();
    await pumpHome(tester, store: store);
    await search(tester, 'chicken');

    final save = find.byTooltip('Save Teriyaki Chicken Casserole');
    await scrollTo(tester, save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Breakfast'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save to 1 list'));
    await tester.pumpAndSettle();

    final breakfast = store.categories.firstWhere((c) => c.name == 'Breakfast');
    expect(breakfast.recipes.map((r) => r.id), contains('52772'));
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
  });

  testWidgets('Recipe card opens its detail page loaded from the API', (
    tester,
  ) async {
    var openedSaved = false;
    await pumpHome(tester, onOpenSavedMeals: () => openedSaved = true);
    await search(tester, 'chicken');

    final card = find.text('Teriyaki Chicken Casserole');
    await scrollTo(tester, card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(backend.requests.last.url.path, '/api/discovery/recipes/52772/');
    expect(find.text('Recipe'), findsOneWidget);
    expect(find.text('2 of 3 ingredients are in your fridge'), findsOneWidget);
    expect(find.text('1 more needed: Soy Sauce'), findsOneWidget);
    expect(find.text('3/4 cup'), findsOneWidget);
    expect(find.text('+ Missing'), findsOneWidget);
    await scrollTo(tester, find.text('Bake it.'));

    await tester.tap(find.byTooltip('Save to list'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Breakfast'));
    await tester.pump();
    await tester.tap(find.text('Save to 1 list'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark), findsOneWidget);

    await tester.tap(find.text('Cook this recipe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View in Saved Meals'));
    await tester.pumpAndSettle();
    expect(openedSaved, isTrue);
    expect(find.byType(RecipeDetailScreen), findsNothing);
  });

  testWidgets('Recipe detail shows an error when the recipe is missing', (
    tester,
  ) async {
    backend.detailStatus = 404;
    await pumpHome(tester);
    await search(tester, 'chicken');

    final card = find.text('Teriyaki Chicken Casserole');
    await scrollTo(tester, card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.text('Recipe not found.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  Future<void> openDetailPlanner(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: MainShell(discoveryApi: backend.api)),
    );
    await search(tester, 'chicken');

    final card = find.text('Teriyaki Chicken Casserole');
    await scrollTo(tester, card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);

    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.byType(RecipeDetailScreen), findsNothing);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 3);
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('schedules the opened recipe on Wednesday of the next week', (
    tester,
  ) async {
    final planner = PlannerBackend();
    await http.runWithClient(() async {
      await openDetailPlanner(tester);
      await tap(tester, find.byTooltip('Next week'));
      await tap(tester, find.text('Wed'));
      await tap(tester, find.byTooltip('Schedule Dinner'));

      final firstMonday = DateTime.parse(planner.weekReads.first);
      final wednesday = firstMonday.add(const Duration(days: 9));
      final date = wednesday.toIso8601String().split('T').first;
      final write = planner.writes.single;
      expect(write.url.path, '/api/meals-planner/menu/$date/dinner/');
      expect(jsonDecode(write.body), {'recipe': 'mealdb:52772'});
      expect(find.text('Teriyaki tersimpan di Django'), findsOneWidget);
      expect(find.text('1 of 21 meals'), findsOneWidget);

      final displayedWeek = planner.weekReads.last;
      final readCount = planner.weekReads.length;
      await tap(tester, find.byTooltip('Update schedule'));
      expect(planner.weekReads.length, readCount + 1);
      expect(planner.weekReads.last, displayedWeek);
      expect(find.text('Teriyaki tersimpan di Django'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient(planner.handle));
  });

  testWidgets('cancelling a replacement or a failed write keeps the old meal', (
    tester,
  ) async {
    final planner = PlannerBackend(dinner: 'Menu lama', rejectWrite: true);
    await http.runWithClient(() async {
      await openDetailPlanner(tester);
      await tap(tester, find.text('Wed'));
      await tap(tester, find.byTooltip('Replace Dinner'));
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      await tap(
        tester,
        find.descendant(of: dialog, matching: find.text('Cancel')),
      );
      expect(planner.writes, isEmpty);
      expect(find.text('Menu lama'), findsOneWidget);

      await tap(tester, find.byTooltip('Replace Dinner'));
      await tap(
        tester,
        find.descendant(of: dialog, matching: find.text('Replace meal')),
      );
      expect(planner.writes, hasLength(1));
      expect(find.text('This date or recipe is unavailable.'), findsOneWidget);
      expect(find.text('Menu lama'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient(planner.handle));
  });

  testWidgets('guest can schedule the opened recipe for this session only', (
    tester,
  ) async {
    AuthService.instance.token = null;
    final planner = PlannerBackend();
    await http.runWithClient(() async {
      await openDetailPlanner(tester);
      await tap(tester, find.text('Wed'));
      await tap(tester, find.byTooltip('Schedule Dinner'));
      expect(find.text('Teriyaki Chicken Casserole'), findsOneWidget);
      expect(find.text('1 of 21 meals'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(home: MainShell(discoveryApi: backend.api)),
      );
      await tap(tester, find.text('Planner'));
      await tap(tester, find.text('Wed'));
      expect(find.text('0 of 21 meals'), findsOneWidget);
      expect(find.text('Teriyaki Chicken Casserole'), findsNothing);
      expect(planner.writes, isEmpty);
      expect(planner.weekReads, isEmpty);
      await tester.pumpWidget(const SizedBox());
    }, () => MockClient(planner.handle));
  });

  testWidgets(
    'cancelling the selected recipe restores the normal slot actions',
    (tester) async {
      final planner = PlannerBackend();
      await http.runWithClient(() async {
        await openDetailPlanner(tester);
        await tap(tester, find.text('Cancel'));
        expect(find.byTooltip('Schedule Breakfast'), findsNothing);
        expect(find.byTooltip('Add Breakfast'), findsOneWidget);
        expect(find.text('0 of 21 meals'), findsOneWidget);
        expect(planner.writes, isEmpty);
        await tester.pumpWidget(const SizedBox());
      }, () => MockClient(planner.handle));
    },
  );
}
