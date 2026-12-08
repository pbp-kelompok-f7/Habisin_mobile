import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/screens/planner_screen.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const catalogName = 'Resep dari katalog';
const savedName = 'Menu tersimpan di server';

http.Response catalog() => http.Response(
  jsonEncode({
    'recipes': [
      {
        'id': 'mealdb:52772',
        'name': catalogName,
        'ingredients': ['Lobak'],
      },
    ],
  }),
  200,
);

http.Response week(String monday, {String? name, int? day}) {
  return http.Response(
    jsonEncode({
      'week': monday,
      'meals': {
        if (name != null) '${day!}': {'breakfast': 'planned:12'},
      },
      'recipes': [
        if (name != null)
          {
            'id': 'planned:12',
            'name': name,
            'ingredients': ['Lobak'],
          },
      ],
    }),
    200,
  );
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  final auth = AuthService.instance;

  setUp(() => auth.token = 'owner');
  tearDown(() => auth.token = null);

  testWidgets(
    'loads the signed-in week, confirms edits from Django and keeps a rejected edit out of the plan',
    (tester) async {
      late String monday;
      final writes = <String>[];
      var rejectWrite = false;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/recipes/')) return catalog();
        expectSync(request.headers['Authorization'], 'Token owner');
        if (request.url.path.endsWith('/week/')) {
          monday = request.url.queryParameters['week']!;
          return week(monday);
        }
        expectSync(
          request.url.path,
          matches(r'^/api/meals-planner/menu/\d{4}-\d{2}-\d{2}/breakfast/$'),
        );
        writes.add(request.method);
        if (request.method == 'DELETE') return week(monday);
        expectSync(jsonDecode(request.body), {'recipe': 'mealdb:52772'});
        if (rejectWrite) return http.Response('{}', 400);
        final day = DateTime.parse(request.url.pathSegments[3]).weekday - 1;
        return week(monday, name: savedName, day: day);
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(home: PlannerScreen(weeks: {})));
        await tester.pumpAndSettle();
        await tap(tester, find.byTooltip('Tambah Sarapan'));
        await tap(tester, find.text(catalogName));
        await tap(tester, find.text('Tambahkan ke sarapan'));
        expect(find.text(savedName), findsOneWidget);
        await tap(tester, find.byTooltip('Hapus Sarapan'));
        expect(find.text(savedName), findsNothing);

        rejectWrite = true;
        await tap(tester, find.byTooltip('Tambah Sarapan'));
        await tap(tester, find.text(catalogName));
        await tap(tester, find.text('Tambahkan ke sarapan'));
        expect(find.text(catalogName), findsNothing);
        expect(find.byTooltip('Ganti Sarapan'), findsNothing);
        expect(writes, ['PUT', 'DELETE', 'PUT']);
        await tester.pumpWidget(const SizedBox());
      }, () => client);
    },
  );

  testWidgets(
    'refresh reads changes from the website for the same selected week and day',
    (tester) async {
      final dates = <String>[];
      final refreshed = Completer<http.Response>();
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/recipes/')) return catalog();
        expectSync(request.method, 'GET');
        expectSync(request.url.path, '/api/meals-planner/week/');
        expectSync(request.headers['Authorization'], 'Token owner');
        dates.add(request.url.queryParameters['week']!);
        if (dates.length == 1) return week(dates.first);
        return refreshed.future;
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(home: PlannerScreen(weeks: {})));
        await tester.pumpAndSettle();
        await tap(tester, find.text('Sel'));
        final button = find.byWidgetPredicate(
          (widget) =>
              widget is IconButton && widget.tooltip == 'Perbarui jadwal',
        );
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pump();
        expect(tester.widget<IconButton>(button).onPressed, isNull);
        expect(dates, [dates.first, dates.first]);
        refreshed.complete(week(dates.first, name: 'Menu dari web', day: 1));
        await tester.pumpAndSettle();
        expect(find.text('Menu dari web'), findsOneWidget);
        expect(find.text('1 dari 21 waktu makan'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }, () => client);
    },
  );

  testWidgets(
    'a late week from a previous account cannot replace the new plan, and logout clears private meals',
    (tester) async {
      final firstResponse = Completer<http.Response>();
      late String monday;
      final day = DateTime.now().weekday - 1;
      final tokens = <String?>[];
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/recipes/')) return catalog();
        expectSync(request.url.path, '/api/meals-planner/week/');
        monday = request.url.queryParameters['week']!;
        final token = request.headers['Authorization'];
        tokens.add(token);
        if (token == 'Token owner') return firstResponse.future;
        return week(monday, name: 'Menu akun kedua', day: day);
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(home: PlannerScreen(weeks: {})));
        await tester.pump();
        auth.token = 'second-owner';
        await tester.pumpAndSettle();
        expect(find.text('Menu akun kedua'), findsOneWidget);
        firstResponse.complete(
          week(monday, name: 'Menu akun pertama', day: day),
        );
        await tester.pumpAndSettle();
        expect(find.text('Menu akun pertama'), findsNothing);
        expect(find.text('Menu akun kedua'), findsOneWidget);
        auth.token = null;
        await tester.pumpAndSettle();
        expect(find.text('Menu akun kedua'), findsNothing);
        expect(tokens, ['Token owner', 'Token second-owner']);
        await tester.pumpWidget(const SizedBox());
      }, () => client);
    },
  );
}
