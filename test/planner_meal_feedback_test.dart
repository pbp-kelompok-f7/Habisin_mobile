import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/features/planner/screens/planner_screen.dart';
import 'package:habisin_mobile/features/planner/widgets/week_summary.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const recipe = MealRecipe(id: 'mealdb:12', name: 'Menu tes', ingredients: []);

void main() {
  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'shopping chips and the empty state reflect the inventory response',
    (tester) async {
      Future<void> show(List<String>? missing) async {
        final plan = WeeklyPlan(shoppingIngredients: missing)
          ..assign(
            0,
            MealSlot.dinner,
            const MealRecipe(
              id: 'mealdb:1',
              name: 'Sup',
              ingredients: ['Bawang', 'Wortel'],
            ),
          );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: WeekSummary(plan: plan)),
          ),
        );
      }

      await show(['Wortel']);
      expect(find.text('Perlu dibeli minggu ini'), findsOneWidget);
      expect(find.text('1 bahan'), findsOneWidget);
      expect(find.text('Wortel'), findsOneWidget);
      expect(find.text('Bawang'), findsNothing);
      await show([]);
      expect(
        find.text('Semua bahan yang tercantum sudah ada di kulkasmu.'),
        findsOneWidget,
      );
      await show(null);
      expect(find.text('Bahan menu minggu ini'), findsOneWidget);
      expect(find.text('Bawang'), findsOneWidget);
      expect(find.text('2 bahan'), findsOneWidget);
    },
  );

  testWidgets('undo removes only the slot just filled in the guest plan', (
    tester,
  ) async {
    final plans = <DateTime, WeeklyPlan>{};
    await tester.pumpWidget(
      MaterialApp(
        home: PlannerScreen(weeks: plans, recipeToSchedule: recipe),
      ),
    );
    await tap(tester, find.text('Rab'));
    await tap(tester, find.byTooltip('Jadwalkan Sarapan'));
    await tap(tester, find.byTooltip('Jadwalkan Makan malam'));
    expect(plans.values.single.total, 2);
    await tap(tester, find.text('Urungkan'));
    expect(plans.values.single.mealFor(2, MealSlot.breakfast), recipe);
    expect(plans.values.single.mealFor(2, MealSlot.dinner), isNull);
  });

  testWidgets(
    'undo deletes the saved server slot and a refresh invalidates prior undo',
    (tester) async {
      final auth = AuthService.instance;
      auth.token = 'owner';
      addTearDown(() => auth.token = null);
      final writes = <String>[];
      late String week;
      var stored = false;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              home: PlannerScreen(weeks: {}, recipeToSchedule: recipe),
            ),
          );
          await tester.pumpAndSettle();
          await tap(tester, find.text('Rab'));
          await tap(tester, find.byTooltip('Jadwalkan Sarapan'));
          await tap(tester, find.text('Urungkan'));
          expect(stored, isFalse);
          await tap(tester, find.byTooltip('Jadwalkan Sarapan'));
          final oldUndo = tester
              .widget<SnackBarAction>(find.byType(SnackBarAction))
              .onPressed;
          await tap(tester, find.byTooltip('Perbarui jadwal'));
          oldUndo();
          expect(stored, isTrue);
          expect(writes, ['PUT', 'DELETE', 'PUT']);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/recipes/')) {
            return http.Response('{"recipes":[]}', 200);
          }
          if (request.method == 'GET') {
            week = request.url.queryParameters['week']!;
          } else {
            final wednesday = DateTime.parse(week).add(const Duration(days: 2));
            expectSync(
              request.url.path,
              '/api/meals-planner/menu/${wednesday.toIso8601String().split("T").first}/breakfast/',
            );
            expectSync(request.headers['Authorization'], 'Token owner');
            writes.add(request.method);
            stored = request.method == 'PUT';
          }
          return http.Response(
            jsonEncode({
              'week': week,
              'recipes': [
                if (stored)
                  {'id': 'planned:1', 'name': recipe.name, 'ingredients': []},
              ],
              'meals': {
                if (stored) '2': {'breakfast': 'planned:1'},
              },
            }),
            200,
          );
        }),
      );
    },
  );

  testWidgets('a different day, week, or account invalidates an earlier undo', (
    tester,
  ) async {
    final plans = <DateTime, WeeklyPlan>{};
    final writes = <String>[];
    final auth = AuthService.instance;
    addTearDown(() => auth.token = null);
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            home: PlannerScreen(weeks: plans, recipeToSchedule: recipe),
          ),
        );
        await tap(tester, find.text('Rab'));
        await tap(tester, find.byTooltip('Jadwalkan Sarapan'));
        final oldDay = tester
            .widget<SnackBarAction>(find.byType(SnackBarAction))
            .onPressed;
        await tap(tester, find.text('Kam'));
        oldDay();
        expect(plans.values.single.total, 1);
        expect(find.text('Urungkan'), findsNothing);

        await tap(tester, find.byTooltip('Jadwalkan Makan siang'));
        final oldWeek = tester
            .widget<SnackBarAction>(find.byType(SnackBarAction))
            .onPressed;
        await tap(tester, find.byTooltip('Minggu berikutnya'));
        oldWeek();
        expect(plans.values.first.total, 2);
        expect(plans.values.last.total, 0);

        await tap(tester, find.byTooltip('Jadwalkan Makan malam'));
        final oldUser = tester
            .widget<SnackBarAction>(find.byType(SnackBarAction))
            .onPressed;
        auth.token = 'other-account';
        await tester.pumpAndSettle();
        oldUser();
        expect(writes, isEmpty);
        expect(plans.values.last.total, 1);
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((request) async {
        if (request.method != 'GET') writes.add(request.method);
        return http.Response(
          jsonEncode({
            'week': request.url.queryParameters['week'],
            'recipes': [],
            'meals': {},
          }),
          200,
        );
      }),
    );
  });
}
