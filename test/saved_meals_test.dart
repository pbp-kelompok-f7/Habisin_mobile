import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/app/main_shell.dart';
import 'package:habisin_mobile/features/home/home_screen.dart';
import 'package:habisin_mobile/features/saved_meals/models/saved_meal.dart';
import 'package:habisin_mobile/features/saved_meals/screens/history_page.dart';
import 'package:habisin_mobile/features/saved_meals/screens/saved_meals_page.dart';
import 'package:habisin_mobile/features/saved_meals/services/saved_meals_api.dart';
import 'package:habisin_mobile/features/saved_meals/widgets/saved_meal_card.dart';
import 'package:habisin_mobile/features/saved_meals/widgets/saved_meals_tab_switcher.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(() {
    SavedMealsSync.instance.reset();
  });

  group('SavedMeals DRF model parsing', () {
    test('parses SavedMealsOverview payload matching DRF serializer', () {
      final overview = SavedMealsOverview.fromJson({
        'saved_meals': [
          {
            'id': 11,
            'recipe_id': 52772,
            'recipe_name': 'Honey Grilled Chicken',
            'image_url': 'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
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
      expect(
        overview.savedMeals.first.imageUrl,
        'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
      );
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

  group('SavedMealsApi unit tests with MockClient', () {
    test('fetchOverview sends Token header and parses overview JSON', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'saved_meals': [
              {
                'id': 11,
                'recipe_id': 52772,
                'recipe_name': 'Honey Grilled Chicken',
                'image_url': 'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
                'cooking_time_minutes': 40,
                'portions_saved': 3,
                'ingredients_saved_kg': 0.6,
                'protein_grams': 34,
                'calories_kcal': 420,
                'ingredients': 'Chicken, Honey, Water',
                'notes': '',
                'status': 'SAVED',
                'is_favorite': false,
              },
            ],
            'history_meals': [
              {
                'id': 12,
                'recipe_id': null,
                'recipe_name': 'Spinach Cheese Omelet',
                'image_url': '',
                'cooking_time_minutes': 15,
                'portions_saved': 2,
                'ingredients_saved_kg': 0.4,
                'protein_grams': 18,
                'calories_kcal': 250,
                'ingredients': 'Egg, Spinach, Cheese',
                'notes': 'Great breakfast',
                'status': 'HISTORY',
                'is_favorite': false,
              },
            ],
            'metrics': {
              'total_portions': 2,
              'total_weight': 0.4,
              'recipes_finished': 1,
              'total_protein': 18,
              'total_calories': 250,
            },
          }),
          200,
        );
      });

      final api = SavedMealsApi(
        client: client,
        baseUrl: 'https://example.test',
        tokenProvider: () => 'test-token-123',
      );

      final overview = await api.fetchOverview();
      expect(captured.method, 'GET');
      expect(
        captured.url.toString(),
        'https://example.test/saved-meals/api/overview/',
      );
      expect(captured.headers['Authorization'], 'Token test-token-123');
      expect(overview.savedMeals, hasLength(1));
      expect(overview.historyMeals, hasLength(1));
      expect(overview.metrics.totalWeight, 0.4);
    });

    test(
      'addFromRecipe and deleteSavedMeal call expected DRF endpoints',
      () async {
        var addCalls = 0;
        final calls = <String>[];
        final client = MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.method == 'POST' &&
              request.url.path == '/saved-meals/api/meals/from-recipe/52772/') {
            addCalls++;
            return http.Response(
              jsonEncode({
                'created': addCalls == 1,
                'meal': {
                  'id': 42,
                  'recipe_id': 52772,
                  'recipe_name': 'Teriyaki Chicken Casserole',
                  'image_url': 'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
                  'cooking_time_minutes': 30,
                  'portions_saved': 1,
                  'ingredients_saved_kg': 0.2,
                  'calories_kcal': 450,
                  'protein_grams': 32,
                  'ingredients': 'Chicken, Soy Sauce',
                  'notes': '',
                  'status': 'SAVED',
                },
              }),
              addCalls == 1 ? 201 : 200,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path == '/saved-meals/api/meals/42/') {
            return http.Response(
              jsonEncode({
                'deleted_id': 42,
                'metrics': {
                  'total_portions': 0,
                  'total_weight': 0.0,
                  'recipes_finished': 0,
                  'total_protein': 0,
                  'total_calories': 0,
                },
              }),
              200,
            );
          }
          return http.Response('{"detail": "Not found"}', 404);
        });

        final api = SavedMealsApi(
          client: client,
          baseUrl: 'https://example.test',
          tokenProvider: () => 'tok',
        );

        final first = await api.addFromRecipe(52772);
        expect(first.created, isTrue);
        expect(first.meal.id, 42);
        expect(
          first.meal.imageUrl,
          'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
        );

        final second = await api.addFromRecipe(52772);
        expect(second.created, isFalse);

        final deleted = await api.deleteSavedMeal(42);
        expect(deleted.deletedId, 42);
        expect(calls, [
          'POST /saved-meals/api/meals/from-recipe/52772/',
          'POST /saved-meals/api/meals/from-recipe/52772/',
          'DELETE /saved-meals/api/meals/42/',
        ]);
      },
    );

    test(
      'create, complete, patch history, and delete send expected payloads',
      () async {
        final calls =
            <({String method, String path, Map<String, dynamic>? body})>[];

        final client = MockClient((request) async {
          final decodedBody = request.body.isEmpty
              ? null
              : jsonDecode(request.body) as Map<String, dynamic>;
          calls.add((
            method: request.method,
            path: request.url.path,
            body: decodedBody,
          ));

          if (request.method == 'POST' &&
              request.url.path == '/saved-meals/api/meals/') {
            return http.Response(
              jsonEncode({
                'meal': {
                  'id': 20,
                  'recipe_name': 'Garlic Fried Rice',
                  'ingredients': 'Rice, Garlic, Egg',
                  'cooking_time_minutes': 18,
                  'portions_saved': 2,
                  'ingredients_saved_kg': 0.4,
                  'calories_kcal': 380,
                  'protein_grams': 16,
                  'notes': '',
                  'status': 'SAVED',
                },
                'metrics': {
                  'total_portions': 0,
                  'total_weight': 0.0,
                  'recipes_finished': 0,
                  'total_protein': 0,
                  'total_calories': 0,
                },
              }),
              201,
            );
          }

          if (request.method == 'POST' &&
              request.url.path == '/saved-meals/api/meals/20/complete/') {
            return http.Response(
              jsonEncode({
                'meal': {
                  'id': 20,
                  'recipe_name': 'Garlic Fried Rice',
                  'ingredients': 'Rice, Garlic, Egg',
                  'cooking_time_minutes': 18,
                  'portions_saved': 4,
                  'ingredients_saved_kg': 0.8,
                  'calories_kcal': 760,
                  'protein_grams': 32,
                  'notes': 'Crispy and tasty!',
                  'status': 'HISTORY',
                },
                'metrics': {
                  'total_portions': 4,
                  'total_weight': 0.8,
                  'recipes_finished': 1,
                  'total_protein': 32,
                  'total_calories': 760,
                },
              }),
              200,
            );
          }

          if (request.method == 'PATCH' &&
              request.url.path == '/saved-meals/api/history/20/') {
            return http.Response(
              jsonEncode({
                'meal': {
                  'id': 20,
                  'recipe_name': 'Garlic Fried Rice',
                  'ingredients': 'Rice, Garlic, Egg',
                  'cooking_time_minutes': 18,
                  'portions_saved': 4,
                  'ingredients_saved_kg': 0.8,
                  'calories_kcal': 760,
                  'protein_grams': 32,
                  'notes': 'Updated note',
                  'status': 'HISTORY',
                },
                'metrics': {
                  'total_portions': 4,
                  'total_weight': 0.8,
                  'recipes_finished': 1,
                  'total_protein': 32,
                  'total_calories': 760,
                },
              }),
              200,
            );
          }

          if (request.method == 'DELETE' &&
              request.url.path == '/saved-meals/api/history/20/') {
            return http.Response(
              jsonEncode({
                'deleted_id': 20,
                'metrics': {
                  'total_portions': 0,
                  'total_weight': 0.0,
                  'recipes_finished': 0,
                  'total_protein': 0,
                  'total_calories': 0,
                },
              }),
              200,
            );
          }

          return http.Response('{"detail": "Unexpected request"}', 404);
        });

        final api = SavedMealsApi(
          client: client,
          baseUrl: 'https://example.test',
          tokenProvider: () => 'tok',
        );

        final created = await api.createSavedMeal(
          recipeName: 'Garlic Fried Rice',
          ingredients: 'Rice, Garlic, Egg',
          cookingTimeMinutes: 18,
          portionsSaved: 2,
          caloriesKcal: 380,
        );
        expect(created.meal.id, 20);
        expect(created.meal.status, SavedMealStatus.saved);

        final completed = await api.markMealDone(
          20,
          portionsSaved: 4,
          notes: 'Crispy and tasty!',
        );
        expect(completed.meal.status, SavedMealStatus.history);
        expect(completed.meal.portionsSaved, 4);
        expect(completed.metrics.totalWeight, 0.8);

        final patched = await api.updateHistoryNote(20, 'Updated note');
        expect(patched.meal.notes, 'Updated note');

        final deleted = await api.deleteHistoryMeal(20);
        expect(deleted.deletedId, 20);
        expect(deleted.metrics.recipesFinished, 0);

        expect(calls.map((c) => '${c.method} ${c.path}').toList(), [
          'POST /saved-meals/api/meals/',
          'POST /saved-meals/api/meals/20/complete/',
          'PATCH /saved-meals/api/history/20/',
          'DELETE /saved-meals/api/history/20/',
        ]);
        expect(calls[1].body, {
          'portions_saved': 4,
          'notes': 'Crispy and tasty!',
        });
        expect(calls[2].body, {'notes': 'Updated note'});
      },
    );

    test(
      'throws SavedMealsApiException on 401 and 400 error responses',
      () async {
        final unauthorizedClient = MockClient(
          (_) async => http.Response('{"detail": "Invalid token."}', 401),
        );
        final api401 = SavedMealsApi(
          client: unauthorizedClient,
          baseUrl: 'https://example.test',
          tokenProvider: () => 'bad',
        );

        await expectLater(
          api401.fetchOverview(),
          throwsA(
            isA<SavedMealsApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having(
                  (e) => e.message,
                  'message',
                  'Your session has expired. Please log in again.',
                ),
          ),
        );

        final badRequestClient = MockClient(
          (_) async => http.Response(
            '{"recipe_name": ["Recipe name cannot be blank."]}',
            400,
          ),
        );
        final api400 = SavedMealsApi(
          client: badRequestClient,
          baseUrl: 'https://example.test',
          tokenProvider: () => 'tok',
        );

        await expectLater(
          api400.createSavedMeal(recipeName: ''),
          throwsA(
            isA<SavedMealsApiException>()
                .having((e) => e.statusCode, 'statusCode', 400)
                .having(
                  (e) => e.message,
                  'message',
                  contains('Recipe name cannot be blank.'),
                ),
          ),
        );
      },
    );
  });

  group('SavedMealCard API image rendering & SavedMealsSync', () {
    testWidgets('uses NetworkImage for absolute and relative API image URLs', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SavedMealCard(
                  meal: SavedMeal(
                    id: 1,
                    recipeName: 'Absolute Image Dish',
                    imageUrl: 'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
                  ),
                ),
                SavedMealCard(
                  meal: SavedMeal(
                    id: 2,
                    recipeName: 'Relative Image Dish',
                    imageUrl: '/media/meals/dish.jpg',
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images, hasLength(2));
      expect(
        (images[0].image as NetworkImage).url,
        'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
      );
      expect(
        (images[1].image as NetworkImage).url,
        endsWith('/media/meals/dish.jpg'),
      );
    });

    testWidgets('SavedMealsSync immediately adds and removes cooked recipes', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: SavedMealsPage(initialSavedMeals: [], initialHistoryMeals: []),
        ),
      );

      expect(find.text('No saved meals yet.'), findsOneWidget);

      SavedMealsSync.instance.notifyAdded(
        const SavedMeal(
          id: 52772,
          recipeId: 52772,
          recipeName: 'Teriyaki Chicken Casserole',
          imageUrl: 'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
          ingredients: 'Chicken, Soy Sauce',
        ),
      );
      await tester.pump();

      expect(find.text('Teriyaki Chicken Casserole'), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as NetworkImage).url,
        'https://www.themealdb.com/images/media/meals/wvpsxx1468256321.jpg',
      );

      SavedMealsSync.instance.notifyRemoved(52772);
      await tester.pump();

      expect(find.text('Teriyaki Chicken Casserole'), findsNothing);
      expect(find.text('No saved meals yet.'), findsOneWidget);
    });
  });

  group('SavedMealsPage and HistoryPage offline flows', () {
    testWidgets(
      'renders impact metrics, tabs, search, and filters saved meals',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(const MaterialApp(home: SavedMealsPage()));

        expect(find.text('Saved Meals'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(find.text('\u00b1 1.3 kg of ingredients saved'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('Portions saved'), findsOneWidget);
        expect(find.text('Recipes completed'), findsOneWidget);
        expect(find.text('Protein & calories saved'), findsOneWidget);
        expect(find.text('76g'), findsOneWidget);
        expect(find.text('950kcal'), findsOneWidget);

        expect(find.text('Honey Grilled Chicken'), findsOneWidget);
        expect(find.text('Chicken Carrot Potato Soup'), findsOneWidget);
        expect(find.text('Spinach Cheese Omelet'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Omelet');
        await tester.pumpAndSettle();

        expect(find.text('Spinach Cheese Omelet'), findsOneWidget);
        expect(find.text('Honey Grilled Chicken'), findsNothing);
      },
    );

    testWidgets(
      'marks a saved meal as cooked via bottom sheet and updates History & metrics',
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
        expect(find.text('\u00b1 0.0 kg of ingredients saved'), findsOneWidget);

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
        expect(find.text('\u00b1 0.8 kg of ingredients saved'), findsOneWidget);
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
        expect(
          find.text('\u201cSo good, will make it again!\u201d'),
          findsOneWidget,
        );
      },
    );

    testWidgets('edits history note and deletes with Undo restoring metrics', (
      WidgetTester tester,
    ) async {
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
      expect(find.text('\u00b1 0.8 kg of ingredients saved'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.text('Edit notes').first);
      await tester.pumpAndSettle();

      expect(
        find.text('Honey Grilled Chicken \u00b7 cooked 6 Dec'),
        findsOneWidget,
      );

      final noteField = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(noteField, 'Enak banget! Lain kali kurangi madu.');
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
      expect(find.text('\u00b1 0.2 kg of ingredients saved'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(find.text('Honey Grilled Chicken'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('\u00b1 0.8 kg of ingredients saved'), findsOneWidget);
    });

    testWidgets('adds a new saved meal via + button', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: SavedMealsPage(initialSavedMeals: [], initialHistoryMeals: []),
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

    testWidgets(
      'deletes a saved meal before marking cooked and supports Undo',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(
            home: SavedMealsPage(
              initialSavedMeals: [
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
              initialHistoryMeals: [],
            ),
          ),
        );

        expect(find.text('Honey Grilled Chicken'), findsOneWidget);
        await tester.tap(find.byTooltip('Delete saved meal'));
        await tester.pumpAndSettle();

        expect(find.text('Honey Grilled Chicken'), findsNothing);
        expect(find.text('No saved meals yet.'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(find.text('Honey Grilled Chicken'), findsOneWidget);
      },
    );
  });

  group('SavedMealsPage remote API integration with MockClient', () {
    testWidgets(
      'shows loading indicator then server overview, and retries on error',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        var attempt = 0;
        final firstCompleter = Completer<http.Response>();

        final client = MockClient((request) async {
          attempt++;
          if (attempt == 1) {
            return firstCompleter.future;
          }
          return http.Response(
            jsonEncode({
              'saved_meals': [
                {
                  'id': 51,
                  'recipe_name': 'Server Teriyaki',
                  'ingredients': 'Chicken, Soy Sauce',
                  'cooking_time_minutes': 25,
                  'portions_saved': 2,
                  'ingredients_saved_kg': 0.4,
                  'calories_kcal': 410,
                  'protein_grams': 30,
                  'notes': '',
                  'status': 'SAVED',
                },
              ],
              'history_meals': const [],
              'metrics': {
                'total_portions': 5,
                'total_weight': 1.0,
                'recipes_finished': 2,
                'total_protein': 45,
                'total_calories': 800,
              },
            }),
            200,
          );
        });

        final api = SavedMealsApi(
          client: client,
          baseUrl: 'https://example.test',
          tokenProvider: () => 'tok',
        );

        await tester.pumpWidget(MaterialApp(home: SavedMealsPage(api: api)));
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        firstCompleter.complete(
          http.Response('{"detail": "Server error"}', 500),
        );
        await tester.pumpAndSettle();

        expect(find.text('Server error'), findsOneWidget);
        expect(find.text('Try again'), findsOneWidget);

        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.text('Server Teriyaki'), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text('\u00b1 1.0 kg of ingredients saved'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('45g'), findsOneWidget);
        expect(find.text('800kcal'), findsOneWidget);
      },
    );

    testWidgets(
      'performs add, mark cooked, edit notes, delete and undo against MockClient',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final savedDb = <Map<String, dynamic>>[];
        final historyDb = <Map<String, dynamic>>[];
        var nextId = 300;

        Map<String, dynamic> computeMetrics() {
          var portions = 0;
          var weight = 0.0;
          var protein = 0;
          var calories = 0;
          for (final item in historyDb) {
            portions += item['portions_saved'] as int;
            weight += (item['ingredients_saved_kg'] as num).toDouble();
            protein += item['protein_grams'] as int;
            calories += item['calories_kcal'] as int;
          }
          return {
            'total_portions': portions,
            'total_weight': double.parse(weight.toStringAsFixed(1)),
            'recipes_finished': historyDb.length,
            'total_protein': protein,
            'total_calories': calories,
          };
        }

        final client = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path == '/saved-meals/api/overview/') {
            return http.Response(
              jsonEncode({
                'saved_meals': savedDb,
                'history_meals': historyDb,
                'metrics': computeMetrics(),
              }),
              200,
            );
          }

          if (request.method == 'POST' &&
              request.url.path == '/saved-meals/api/meals/') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final portions = (body['portions_saved'] as num?)?.toInt() ?? 1;
            final meal = {
              'id': nextId++,
              'recipe_id': body['recipe_id'],
              'recipe_name': body['recipe_name'],
              'ingredients': body['ingredients'] ?? '',
              'cooking_time_minutes': body['cooking_time_minutes'] ?? 30,
              'portions_saved': portions,
              'ingredients_saved_kg': double.parse(
                (portions * 0.2).toStringAsFixed(1),
              ),
              'calories_kcal': body['calories_kcal'] ?? 350,
              'protein_grams': body['protein_grams'] ?? 20,
              'notes': body['notes'] ?? '',
              'status': 'SAVED',
              'created_at': '2026-12-09T10:00:00Z',
              'updated_at': '2026-12-09T10:00:00Z',
            };
            savedDb.insert(0, meal);
            return http.Response(
              jsonEncode({'meal': meal, 'metrics': computeMetrics()}),
              201,
            );
          }

          final completeMatch = RegExp(
            r'^/saved-meals/api/meals/(\d+)/complete/$',
          ).firstMatch(request.url.path);
          if (request.method == 'POST' && completeMatch != null) {
            final id = int.parse(completeMatch.group(1)!);
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final idx = savedDb.indexWhere((m) => m['id'] == id);
            final meal = Map<String, dynamic>.from(savedDb.removeAt(idx));
            final portions =
                (body['portions_saved'] as num?)?.toInt() ??
                meal['portions_saved'] as int;
            meal['portions_saved'] = portions;
            meal['ingredients_saved_kg'] = double.parse(
              (portions * 0.2).toStringAsFixed(1),
            );
            meal['notes'] = body['notes'] ?? '';
            meal['status'] = 'HISTORY';
            meal['updated_at'] = '2026-12-09T11:00:00Z';
            historyDb.insert(0, meal);
            return http.Response(
              jsonEncode({'meal': meal, 'metrics': computeMetrics()}),
              200,
            );
          }

          final historyMatch = RegExp(r'^/saved-meals/api/history/(\d+)/$')
              .firstMatch(request.url.path);
          if (historyMatch != null) {
            final id = int.parse(historyMatch.group(1)!);
            final idx = historyDb.indexWhere((m) => m['id'] == id);
            if (request.method == 'PATCH') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              historyDb[idx]['notes'] = body['notes'] ?? '';
              return http.Response(
                jsonEncode({
                  'meal': historyDb[idx],
                  'metrics': computeMetrics(),
                }),
                200,
              );
            }
            if (request.method == 'DELETE') {
              historyDb.removeAt(idx);
              return http.Response(
                jsonEncode({'deleted_id': id, 'metrics': computeMetrics()}),
                200,
              );
            }
          }

          return http.Response('{"detail": "Not found"}', 404);
        });

        final api = SavedMealsApi(
          client: client,
          baseUrl: 'https://example.test',
          tokenProvider: () => 'tok',
        );

        await tester.pumpWidget(MaterialApp(home: SavedMealsPage(api: api)));
        await tester.pumpAndSettle();

        expect(find.text('No saved meals yet.'), findsOneWidget);

        // 1. Add meal via + button
        await tester.tap(find.byTooltip('Add meal'));
        await tester.pumpAndSettle();
        final addFields = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextFormField),
        );
        await tester.enterText(addFields.at(0), 'API Fried Rice');
        await tester.enterText(addFields.at(1), 'Rice, Egg');
        await tester.tap(find.text('Save meal'));
        await tester.pumpAndSettle();
        expect(find.text('API Fried Rice'), findsOneWidget);

        // 2. Mark as cooked with 3 portions and note
        await tester.tap(find.text('Mark as cooked'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Increase servings'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(TextField),
          ),
          'Delicious from API!',
        );
        await tester.tap(find.text('Save to History'));
        await tester.pumpAndSettle();

        expect(find.text('3'), findsOneWidget);
        expect(find.text('\u00b1 0.6 kg of ingredients saved'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);

        // 3. Switch to History tab & edit note
        await tester.tap(
          find.descendant(
            of: find.byType(SavedMealsTabSwitcher),
            matching: find.text('History'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('\u201cDelicious from API!\u201d'), findsOneWidget);

        await tester.tap(find.text('Edit notes'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(TextField),
          ),
          'Edited API note',
        );
        await tester.tap(find.text('Save notes'));
        await tester.pumpAndSettle();
        expect(find.text('\u201cEdited API note\u201d'), findsOneWidget);

        // 4. Delete and Undo
        await tester.tap(find.byTooltip('Remove from History'));
        await tester.pumpAndSettle();
        expect(find.text('API Fried Rice'), findsNothing);
        expect(find.text('\u00b1 0.0 kg of ingredients saved'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(find.text('API Fried Rice'), findsOneWidget);
        expect(find.text('\u00b1 0.6 kg of ingredients saved'), findsOneWidget);
      },
    );

    testWidgets(
      'recovers from 404 when marking an optimistically synced recipe as cooked',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final calls = <String>[];
        var overviewCalls = 0;

        final client = MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' &&
              request.url.path == '/saved-meals/api/overview/') {
            overviewCalls++;
            return http.Response(
              jsonEncode({
                'saved_meals': overviewCalls == 1
                    ? const []
                    : [
                        {
                          'id': 49,
                          'recipe_id': 52846,
                          'recipe_name': 'Chicken & Mushroom Hotpot',
                          'image_url': 'https://www.themealdb.com/images/media/meals/uuuspp1511297945.jpg',
                          'cooking_time_minutes': 30,
                          'portions_saved': 1,
                          'ingredients_saved_kg': 0.2,
                          'calories_kcal': 183,
                          'protein_grams': 9,
                          'ingredients': 'Chicken, Mushrooms',
                          'notes': '',
                          'status': 'SAVED',
                        },
                      ],
                'history_meals': const [],
                'metrics': {
                  'total_portions': 0,
                  'total_weight': 0.0,
                  'recipes_finished': 0,
                  'total_protein': 0,
                  'total_calories': 0,
                },
              }),
              200,
            );
          }

          // First attempt uses optimistic recipeId (52846) -> 404 from Django.
          if (request.method == 'POST' &&
              request.url.path == '/saved-meals/api/meals/52846/complete/') {
            return http.Response(
              '{"detail": "No SavedMeal matches the given query."}',
              404,
            );
          }

          // Retry uses resolved DB primary key (49) -> 200 OK.
          if (request.method == 'POST' &&
              request.url.path == '/saved-meals/api/meals/49/complete/') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'meal': {
                  'id': 49,
                  'recipe_id': 52846,
                  'recipe_name': 'Chicken & Mushroom Hotpot',
                  'image_url': 'https://www.themealdb.com/images/media/meals/uuuspp1511297945.jpg',
                  'cooking_time_minutes': 30,
                  'portions_saved': body['portions_saved'] ?? 1,
                  'ingredients_saved_kg': 0.2,
                  'calories_kcal': 183,
                  'protein_grams': 9,
                  'ingredients': 'Chicken, Mushrooms',
                  'notes': body['notes'] ?? '',
                  'status': 'HISTORY',
                },
                'metrics': {
                  'total_portions': body['portions_saved'] ?? 1,
                  'total_weight': 0.2,
                  'recipes_finished': 1,
                  'total_protein': 9,
                  'total_calories': 183,
                },
              }),
              200,
            );
          }

          return http.Response('{"detail": "Not found"}', 404);
        });

        final api = SavedMealsApi(
          client: client,
          baseUrl: 'https://example.test',
          tokenProvider: () => 'tok',
        );

        await tester.pumpWidget(MaterialApp(home: SavedMealsPage(api: api)));
        await tester.pumpAndSettle();

        // Simulate RecipeDetailScreen pushing an optimistic meal with id == recipeId (52846)
        SavedMealsSync.instance.notifyAdded(
          const SavedMeal(
            id: 52846,
            recipeId: 52846,
            recipeName: 'Chicken & Mushroom Hotpot',
            imageUrl: 'https://www.themealdb.com/images/media/meals/uuuspp1511297945.jpg',
            ingredients: 'Chicken, Mushrooms',
          ),
        );
        await tester.pump();

        expect(find.text('Chicken & Mushroom Hotpot'), findsOneWidget);

        await tester.tap(find.text('Mark as cooked'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save to History'));
        await tester.pumpAndSettle();

        expect(find.text('No saved meals yet.'), findsOneWidget);
        expect(find.text('\u00b1 0.2 kg of ingredients saved'), findsOneWidget);
        expect(calls, [
          'GET /saved-meals/api/overview/',
          'POST /saved-meals/api/meals/52846/complete/',
          'GET /saved-meals/api/overview/',
          'POST /saved-meals/api/meals/49/complete/',
        ]);
      },
    );

    testWidgets(
      'deletes a saved meal via DELETE /saved-meals/api/meals/<id>/ and restores on Undo',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final calls = <String>[];
        final client = MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' &&
              request.url.path == '/saved-meals/api/overview/') {
            return http.Response(
              jsonEncode({
                'saved_meals': [
                  {
                    'id': 77,
                    'recipe_id': 52846,
                    'recipe_name': 'Chicken & Mushroom Hotpot',
                    'image_url': 'https://www.themealdb.com/images/media/meals/uuuspp1511297945.jpg',
                    'cooking_time_minutes': 30,
                    'portions_saved': 1,
                    'ingredients_saved_kg': 0.2,
                    'calories_kcal': 183,
                    'protein_grams': 9,
                    'ingredients': 'Chicken, Mushrooms',
                    'notes': '',
                    'status': 'SAVED',
                  },
                ],
                'history_meals': const [],
                'metrics': {
                  'total_portions': 0,
                  'total_weight': 0.0,
                  'recipes_finished': 0,
                  'total_protein': 0,
                  'total_calories': 0,
                },
              }),
              200,
            );
          }

          if (request.method == 'DELETE' &&
              request.url.path == '/saved-meals/api/meals/77/') {
            return http.Response(
              jsonEncode({
                'deleted_id': 77,
                'metrics': {
                  'total_portions': 0,
                  'total_weight': 0.0,
                  'recipes_finished': 0,
                  'total_protein': 0,
                  'total_calories': 0,
                },
              }),
              200,
            );
          }

          if (request.method == 'POST' &&
              request.url.path == '/saved-meals/api/meals/from-recipe/52846/') {
            return http.Response(
              jsonEncode({
                'created': true,
                'meal': {
                  'id': 78,
                  'recipe_id': 52846,
                  'recipe_name': 'Chicken & Mushroom Hotpot',
                  'image_url': 'https://www.themealdb.com/images/media/meals/uuuspp1511297945.jpg',
                  'cooking_time_minutes': 30,
                  'portions_saved': 1,
                  'ingredients_saved_kg': 0.2,
                  'calories_kcal': 183,
                  'protein_grams': 9,
                  'ingredients': 'Chicken, Mushrooms',
                  'notes': '',
                  'status': 'SAVED',
                },
              }),
              201,
            );
          }

          return http.Response('{"detail": "Not found"}', 404);
        });

        final api = SavedMealsApi(
          client: client,
          baseUrl: 'https://example.test',
          tokenProvider: () => 'tok',
        );

        await tester.pumpWidget(MaterialApp(home: SavedMealsPage(api: api)));
        await tester.pumpAndSettle();

        expect(find.text('Chicken & Mushroom Hotpot'), findsOneWidget);
        await tester.tap(find.byTooltip('Delete saved meal'));
        await tester.pumpAndSettle();

        expect(find.text('Chicken & Mushroom Hotpot'), findsNothing);
        expect(find.text('Undo'), findsOneWidget);

        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();

        expect(find.text('Chicken & Mushroom Hotpot'), findsOneWidget);
        expect(calls, [
          'GET /saved-meals/api/overview/',
          'DELETE /saved-meals/api/meals/77/',
          'POST /saved-meals/api/meals/from-recipe/52846/',
        ]);
      },
    );
  });

  group('Navigation between Home, Saved Meals, and Riwayat', () {
    testWidgets(
      'opens saved meals from the bottom bar and switches to history',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(430, 950));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        Finder navItem(String label) => find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        );

        await tester.pumpWidget(const MaterialApp(home: MainShell()));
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
      },
    );
  });
}
