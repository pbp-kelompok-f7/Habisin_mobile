import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/screens/recipe_picker.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const cached = MealRecipe(
  id: 'mealdb:22',
  name: 'Sup dari katalog',
  ingredients: ['chicken'],
);
const picker = RecipePicker(
  recipes: [cached],
  dayLabel: 'Senin',
  slotLabel: 'Sarapan',
);

http.Response results(
  Map<String, String> names, {
  int page = 1,
  bool more = false,
}) => http.Response(
  jsonEncode({
    'page': page,
    'num_pages': more ? page + 1 : page,
    'count': names.length,
    'has_next': more,
    'recipes': [
      for (final entry in names.entries)
        {
          'id': entry.key,
          'name': entry.value,
          'image': '',
          'ingredients': ['Chicken'],
        },
    ],
  }),
  200,
);

Future<void> search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 180));
  await tester.pump();
}

void main() {
  setUp(() => AuthService.instance.token = 'planner-member');
  tearDown(() => AuthService.instance.token = null);

  testWidgets('selects a recipe outside the preview after an API search', (
    tester,
  ) async {
    MealRecipe? selected;
    final queries = <String?>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () async {
                    selected = await RecipePicker.showForSlot(
                      context,
                      recipes: [cached],
                      dayLabel: 'Sen, 7 Des',
                      slotLabel: 'Sarapan',
                    );
                  },
                  child: const Text('Tambah Sarapan'),
                );
              },
            ),
          ),
        );
        await tester.tap(find.text('Tambah Sarapan'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'teri');
        await tester.pump(const Duration(milliseconds: 100));
        await search(tester, 'teriyaki');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        expect(queries, ['teriyaki']);
        await tester.tap(find.text('Teriyaki Chicken Casserole'));
        await tester.pumpAndSettle();
        expect(selected, isNull);
        await tester.tap(find.text('Tambahkan ke sarapan'));
        await tester.pumpAndSettle();
        expect(selected?.id, 'mealdb:52772');
        expect(selected?.name, 'Teriyaki Chicken Casserole');
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async {
        expectSync(request.url.path, '/api/discovery/recipes/');
        expectSync(request.headers['Authorization'], 'Token planner-member');
        queries.add(request.url.queryParameters['q']);
        return results({'52772': 'Teriyaki Chicken Casserole'});
      }),
    );
  });

  testWidgets('retries with local ingredient matches and merges pages by ID', (
    tester,
  ) async {
    final pages = <String?>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MaterialApp(home: picker));
        await search(tester, 'chicken');
        await tester.pumpAndSettle();
        expect(find.text('Sup dari katalog'), findsOneWidget);
        expect(
          find.text('Menampilkan hasil dari katalog di perangkat.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Coba lagi'));
        await tester.pumpAndSettle();
        expect(find.text('Coba lagi'), findsNothing);
        expect(find.text('Chicken soup'), findsOneWidget);
        expect(find.text('Sup dari katalog'), findsNothing);
        final next = find.text('Muat lebih banyak resep');
        await tester.ensureVisible(next);
        await tester.tap(next);
        await tester.pumpAndSettle();
        expect(pages, ['1', '1', '2']);
        expect(find.text('Chicken curry'), findsOneWidget);
        expect(find.text('2 resep ditemukan'), findsOneWidget);
        expect(next, findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((request) async {
        pages.add(request.url.queryParameters['page']);
        return switch (pages.length) {
          1 => http.Response('', 503),
          2 => results({'22': 'Chicken soup'}, more: true),
          _ => results({'23': 'Chicken curry'}, page: 2),
        };
      }),
    );
  });

  testWidgets(
    'older searches cannot overwrite new results or another session',
    (tester) async {
      final first = Completer<http.Response>();
      final last = Completer<http.Response>();
      await http.runWithClient(
        () async {
          await tester.pumpWidget(const MaterialApp(home: picker));
          await search(tester, 'pertama');
          await search(tester, 'kedua');
          first.complete(results({'22': 'Menu lama'}));
          await tester.pumpAndSettle();
          expect(find.text('Menu baru'), findsOneWidget);
          expect(find.text('Menu lama'), findsNothing);
          await search(tester, 'terakhir');
          AuthService.instance.token = null;
          last.complete(results({'25': 'Menu akun sebelumnya'}));
          await tester.pumpAndSettle();
          expect(find.text('Menu akun sebelumnya'), findsNothing);
          expect(find.text('Sup dari katalog'), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          return switch (request.url.queryParameters['q']) {
            'pertama' => first.future,
            'terakhir' => last.future,
            _ => results({'23': 'Menu baru'}),
          };
        }),
      );
    },
  );
}
