import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/features/planner/services/planner_api.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final api = PlannerApi();
  final monday = DateTime(2026, 11, 30);
  final sunday = DateTime(2026, 12, 6);
  const recipe = MealRecipe(id: 'mealdb:52772', name: 'Sup', ingredients: []);
  const empty = {'week': '2026-11-30', 'meals': {}, 'recipes': []};
  const filled = {
    'week': '2026-11-30',
    'meals': {
      '6': {'dinner': 'planned:15'},
    },
    'recipes': [
      {
        'id': 'planned:15',
        'name': 'Sup',
        'ingredients': ['Wortel'],
        'image_url': '',
      },
    ],
  };

  setUp(() => AuthService.instance.token = 'planner-test');
  tearDown(() => AuthService.instance.token = null);

  test(
    'loads, sets and clears the signed-in week using the Django contract',
    () async {
      final requests = <http.Request>[];
      final mock = MockClient((request) async {
        expect(request.headers['Authorization'], 'Token planner-test');
        requests.add(request);
        return http.Response(
          jsonEncode(request.method == 'PUT' ? filled : empty),
          200,
        );
      });

      await http.runWithClient(() async {
        expect((await api.loadWeek(monday)).total, 0);
        final saved = await api.setMeal(sunday, MealSlot.dinner, recipe);
        expect(saved.mealFor(6, MealSlot.dinner)?.id, 'planned:15');
        expect(saved.ingredients, ['Wortel']);
        expect((await api.removeMeal(sunday, MealSlot.dinner)).total, 0);
      }, () => mock);

      final slotUrl = ApiConfig.endpoint(
        '/api/meals-planner/menu/2026-12-06/dinner/',
      );
      expect(requests.map((request) => request.method), [
        'GET',
        'PUT',
        'DELETE',
      ]);
      expect(
        requests[0].url,
        ApiConfig.endpoint('/api/meals-planner/week/?week=2026-11-30'),
      );
      expect(requests[1].url, slotUrl);
      expect(jsonDecode(requests[1].body), {'recipe': 'mealdb:52772'});
      expect(requests[2].url, slotUrl);
      expect(requests[2].body, isEmpty);
    },
  );

  test(
    'never treats a rejected or malformed week response as an empty plan',
    () async {
      final responses = [
        http.Response('{"detail":"Invalid token."}', 401),
        http.Response('unavailable', 503),
        http.Response(
          '{"week":"2026-11-30","meals":{"1":{"lunch":"planned:99"}},"recipes":[]}',
          200,
        ),
        http.Response(jsonEncode({...empty, 'week': '2026-12-07'}), 200),
      ];
      for (final response in responses) {
        await http.runWithClient(() async {
          await expectLater(
            api.loadWeek(monday),
            throwsA(isA<PlannerApiException>()),
          );
        }, () => MockClient((_) async => response));
      }
    },
  );

  test('a guest cannot send a private planner request', () async {
    AuthService.instance.token = null;
    await http.runWithClient(() async {
      await expectLater(
        api.loadWeek(monday),
        throwsA(isA<PlannerApiException>()),
      );
    }, () => MockClient((_) => fail('Guest data must stay on the device.')));
  });
}
