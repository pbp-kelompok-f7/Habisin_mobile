import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmarks_store.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/home/home_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final (guest, byIngredient, description) in [
    (true, false, 'a guest signs in and gets results for the original keyword'),
    (true, true, 'signing in preserves a guest ingredient-only search'),
    (
      false,
      false,
      'signing in again retries even when Django reissues the same token',
    ),
  ]) {
    testWidgets(description, (tester) async {
      final auth = AuthService.instance;
      auth.token = guest ? null : 'mobile-token';
      addTearDown(() {
        auth.token = null;
        auth.profile = null;
      });
      tester.view.physicalSize = const Size(430, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final queries = <Map<String, List<String>>>[];
      var loggedIn = false;
      final client = MockClient((request) async {
        if (request.url.path == '/api/auth/login/') {
          loggedIn = true;
          return http.Response(
            '{"token":"mobile-token","profile":{"name":"Ayu"}}',
            200,
          );
        }
        expectSync(request.url.path, '/api/discovery/recipes/');
        queries.add(request.url.queryParametersAll);
        if (!loggedIn) {
          expectSync(
            request.headers['Authorization'],
            guest ? isNull : 'Token mobile-token',
          );
          return http.Response('{}', guest ? 403 : 401);
        }
        expectSync(request.headers['Authorization'], 'Token mobile-token');
        return http.Response(
          jsonEncode({
            'page': 1,
            'num_pages': 1,
            'count': 1,
            'has_next': false,
            'recipes': [
              {
                'id': '52772',
                'name': 'Teriyaki Chicken',
                'image': '',
                'ingredients': ['Chicken'],
              },
            ],
          }),
          200,
        );
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MaterialApp(
            home: MyHomePage(
              bookmarks: BookmarksStore([]),
              api: DiscoveryApi(
                client: client,
                baseUrl: 'https://test.invalid',
              ),
            ),
          ),
        );
        if (byIngredient) {
          await tester.tap(find.widgetWithText(ActionChip, 'Tambah'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            ),
            'sesame',
          );
          await tester.tap(find.widgetWithText(FilledButton, 'Tambah'));
        } else {
          await tester.enterText(find.byType(TextField), 'teriyaki');
          await tester.testTextInput.receiveAction(TextInputAction.search);
        }
        await tester.pumpAndSettle();
        final signIn = find.widgetWithText(
          FilledButton,
          guest ? 'Masuk' : 'Masuk lagi',
        );
        await tester.scrollUntilVisible(
          signIn,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(signIn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextFormField).first,
          'ayu@example.invalid',
        );
        await tester.enterText(
          find.byType(TextFormField).last,
          'test-password',
        );
        final login = find.widgetWithText(FilledButton, 'Login');
        await tester.ensureVisible(login);
        await tester.pumpAndSettle();
        await tester.tap(login);
        await tester.pumpAndSettle();

        final search = {
          if (byIngredient) 'ingredient': ['sesame'] else 'q': ['teriyaki'],
          'page': ['1'],
        };
        expect(queries, [search, search]);
        expect(find.text('Teriyaki Chicken'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }, () => client);
    });
  }
}
