import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/screens/planner_screen.dart';
import 'package:habisin_mobile/features/planner/screens/recipe_picker.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const picker = MaterialApp(
  home: RecipePicker(
    recipes: sampleRecipes,
    dayLabel: 'Monday',
    slotLabel: 'Breakfast',
  ),
);

http.Response recipes({String? name}) => http.Response(
  jsonEncode({
    'recipes': [
      if (name != null)
        {
          'id': 'mealdb:52772',
          'name': name,
          'ingredients': ['Bayam'],
        },
    ],
  }),
  200,
);

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  final auth = AuthService.instance;
  setUp(() => auth.token = 'owner');
  tearDown(() => auth.token = null);

  testWidgets('schedules a saved recipe even when the public catalog is down', (
    tester,
  ) async {
    var privateReads = 0;
    late String monday;
    final writes = <String>[];
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/recipes/')) return http.Response('', 503);
      expectSync(request.headers['Authorization'], 'Token owner');
      if (request.url.path.endsWith('/saved-recipes/')) {
        expectSync(request.method, 'GET');
        privateReads++;
        return recipes(name: 'Sup tersimpan $privateReads');
      }
      if (request.url.path.endsWith('/week/')) {
        monday = request.url.queryParameters['week']!;
        return http.Response(
          jsonEncode({'week': monday, 'recipes': [], 'meals': {}}),
          200,
        );
      }
      expectSync(request.method, 'PUT');
      final day = DateTime.parse(request.url.pathSegments[3]).weekday - 1;
      writes.add(jsonDecode(request.body)['recipe'] as String);
      return http.Response(
        jsonEncode({
          'week': monday,
          'recipes': [
            {
              'id': 'planned:1',
              'name': 'Sup terjadwal',
              'ingredients': ['Bayam'],
            },
          ],
          'meals': {
            '$day': {'breakfast': 'planned:1'},
          },
        }),
        200,
      );
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(MaterialApp(home: PlannerScreen(weeks: {})));
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Add Breakfast'));
      expect(privateReads, 0);
      await tap(tester, find.text('Bookmarks'));
      await tap(tester, find.text('Sup tersimpan 1'));
      expect(writes, isEmpty);
      await tap(tester, find.text('Add to breakfast'));
      expect(writes, ['mealdb:52772']);
      expect(find.text('Sup terjadwal'), findsOneWidget);
      await tap(tester, find.byTooltip('Replace Breakfast'));
      await tap(tester, find.text('Bookmarks'));
      expect(find.text('Sup tersimpan 2'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }, () => client);
  });

  testWidgets(
    'public recipes stay usable during errors and retry can return a truly empty list',
    (tester) async {
      var requests = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(picker);
          await tap(tester, find.text('Bookmarks'));
          expect(
            find.text('Saved recipes could not be loaded.'),
            findsOneWidget,
          );
          await tap(tester, find.text('Matches fridge'));
          expect(find.text(sampleRecipes.first.name), findsOneWidget);
          await tap(tester, find.text('Bookmarks'));
          await tap(tester, find.text('Try again'));
          expect(
            find.text('No saved recipes on this account yet.'),
            findsOneWidget,
          );
          expect(find.text(sampleRecipes.first.name), findsNothing);
          expect(requests, 2);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient(
          (_) async => ++requests == 1 ? http.Response('', 503) : recipes(),
        ),
      );
    },
  );

  testWidgets(
    'account changes discard late private results and visible saved recipes',
    (tester) async {
      final previous = Completer<http.Response>();
      final tokens = <String?>[];
      await http.runWithClient(
        () async {
          await tester.pumpWidget(picker);
          await tester.tap(find.text('Bookmarks'));
          await tester.pump();
          auth.token = 'next';
          await tester.pumpAndSettle();
          await tap(tester, find.text('Bookmarks'));
          expect(find.text('Sup kedua'), findsOneWidget);
          previous.complete(recipes(name: 'Sup pertama'));
          await tester.pumpAndSettle();
          expect(find.text('Sup pertama'), findsNothing);
          expect(find.text('Sup kedua'), findsOneWidget);
          auth.token = null;
          await tester.pumpAndSettle();
          expect(find.text('Sup kedua'), findsNothing);
          expect(find.text('Bookmarks'), findsNothing);
          expect(find.text(sampleRecipes.first.name), findsOneWidget);
          auth.token = 'owner';
          await tester.pumpWidget(
            const MaterialApp(
              home: RecipePicker.catalog(recipes: sampleRecipes),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Bookmarks'), findsNothing);
          expect(tokens, ['Token owner', 'Token next']);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          tokens.add(request.headers['Authorization']);
          return tokens.length == 1
              ? previous.future
              : recipes(name: 'Sup kedua');
        }),
      );
    },
  );
}
