import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/discovery/widgets/save_to_category_sheet.dart';
import 'package:habisin_mobile/features/planner/services/recipe_catalog.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const recipe = MealRecipe(
  id: '52772',
  name: 'Teriyaki',
  ingredients: ['Chicken'],
);

class BookmarkBackend {
  final saved = <String>{};
  bool reject = false;
  Completer<void>? delayedWrite;

  Future<http.Response> handle(http.Request req) async {
    final token = req.headers['Authorization'];
    expect(token, anyOf('Token A', 'Token B'));
    final id = token == 'Token A' ? 11 : 22;
    final hasRecipe = saved.contains(token);
    final category = {
      'id': id,
      'name': 'Favourites',
      'is_default': true,
      'recipe_count': hasRecipe ? 1 : 0,
    };
    final row = {
      'id': 52772,
      'name': recipe.name,
      'image': '',
      'ingredients': recipe.ingredients,
    };
    final path = req.url.path;
    Object body;
    if (path == '/api/bookmarks/categories/') {
      body = [category];
    } else if (path == '/api/bookmarks/categories/$id/recipes/') {
      body = {
        'recipes': [if (hasRecipe) row],
        'has_next': false,
      };
    } else if (path == '/api/bookmarks/recipes/52772/categories/') {
      expect(req.method, 'PUT');
      final ids = jsonDecode(req.body)['category_ids'] as List;
      expect(ids, everyElement(id));
      await delayedWrite?.future;
      if (reject) return http.Response('{}', 503);
      if (ids.isEmpty) {
        saved.remove(token);
      } else {
        saved.add(token!);
      }
      body = {'bookmarked': ids.isNotEmpty};
    } else if (path == '/api/meals-planner/saved-recipes/') {
      body = {
        'recipes': [
          if (hasRecipe) {...row, 'id': 'mealdb:52772'},
        ],
      };
    } else {
      fail('Unexpected request: ${req.method} $path');
    }
    return http.Response(jsonEncode(body), 200);
  }
}

void main() {
  final auth = AuthService.instance;
  tearDown(() => auth.token = null);

  testWidgets(
    'saving a bookmark from the sheet persists to Planner and a fresh store, scoped per account',
    (tester) async {
      final backend = BookmarkBackend();
      await http.runWithClient(() async {
        auth.token = 'A';
        final store = BookmarksStore.connected();
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showSaveToCategorySheet(
                    context,
                    recipe: recipe,
                    store: store,
                  ),
                  child: const Text('Bookmarks'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Bookmarks'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Favourites'));
        await tester.pump();
        backend.reject = true;
        await tester.tap(find.text('Save to 1 list'));
        await tester.pumpAndSettle();
        expect(find.textContaining('could not be processed'), findsOneWidget);
        expect(store.isSaved(recipe), isFalse);
        backend.reject = false;
        await tester.tap(find.text('Save to 1 list'));
        await tester.pumpAndSettle();
        expect(find.text('Save to...'), findsNothing);
        expect((await fetchSavedPlannerRecipes()).single.id, 'mealdb:52772');
        store.dispose();
        final restored = BookmarksStore.connected();
        await restored.load();
        expect(restored.isSaved(recipe), isTrue);
        auth.token = 'B';
        expect(restored.categories, isEmpty);
        await restored.load();
        expect(restored.isSaved(recipe), isFalse);
        expect(await fetchSavedPlannerRecipes(), isEmpty);
        restored.dispose();
        await tester.pumpWidget(const SizedBox());
      }, () => MockClient(backend.handle));
    },
  );

  test(
    'a late save from account A never updates the collection of account B',
    () async {
      final backend = BookmarkBackend()..delayedWrite = Completer<void>();
      await http.runWithClient(() async {
        auth.token = 'A';
        final store = BookmarksStore.connected();
        await store.load();
        final saving = store.saveTo(recipe, {store.categories.single});
        final stale = expectLater(saving, throwsA(isA<BookmarkException>()));
        auth.token = 'B';
        await store.load();
        backend.delayedWrite!.complete();
        await stale;
        expect(store.isSaved(recipe), isFalse);
        expect(await fetchSavedPlannerRecipes(), isEmpty);
        store.dispose();
      }, () => MockClient(backend.handle));
    },
  );
}
