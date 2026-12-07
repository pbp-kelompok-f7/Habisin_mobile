import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/discovery/services/discovery_api.dart';
import 'package:habisin_mobile/features/planner/services/recipe_catalog.dart';
import 'package:habisin_mobile/features/saved_meals/services/saved_meals_endpoints.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('joins the server and route with one slash and preserves the query', () {
    final uri = ApiConfig.endpoint(
      '/saved-meals/api/meals/?status=SAVED',
      baseUrl: 'http://10.0.2.2:8010/',
    );
    expect(
      uri.toString(),
      'http://10.0.2.2:8010/saved-meals/api/meals/?status=SAVED',
    );
  });

  test('auth, discovery, saved meals and the planner use the configured Django server', () async {
    const configured = String.fromEnvironment('BASE_API_URL');
    final server = configured.trim().isEmpty
        ? 'https://risyad-athaya-habisin.pws.cs.ui.ac.id'
        : configured.trim().replaceFirst(RegExp(r'/+$'), '');

    expect(
      AuthService.instance.url('/api/auth/login/').toString(),
      '$server/api/auth/login/',
    );
    expect(
      SavedMealsEndpoints.buildUrl(SavedMealsEndpoints.overview),
      '$server/saved-meals/api/overview/',
    );

    final discovery = DiscoveryApi(
      client: MockClient((request) async {
        expect(request.url.toString(), '$server/api/discovery/recipes/?page=1');
        return http.Response(
          '{"page":1,"num_pages":1,"count":0,"has_next":false,"recipes":[]}',
          200,
        );
      }),
    );
    expect((await discovery.getRecipes()).recipes, isEmpty);

    final client = MockClient((request) async {
      expect(request.url.toString(), '$server/api/meals-planner/recipes/');
      return http.Response('{"recipes":[]}', 200);
    });
    final recipes = await http.runWithClient(
      () => fetchPlannerRecipes(),
      () => client,
    );
    expect(recipes, isEmpty);
  });
}
