import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/planner/services/cache/catalog_cache.dart';
import 'package:habisin_mobile/features/planner/services/recipe_catalog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemoryCatalogCache extends PlannerCatalogCache {
  final values = <String, String>{};
  bool unavailable = false;

  @override
  Future<String?> read(String key) async {
    if (unavailable) throw UnsupportedError('Storage blocked');
    return values[key];
  }

  @override
  Future<void> write(String key, String json) async {
    if (unavailable) throw UnsupportedError('Storage blocked');
    values[key] = json;
  }
}

void main() {
  const server = 'http://localhost:8010';
  final online = MockClient(
    (_) async => http.Response(
      jsonEncode({
        'recipes': [
          {
            'id': 'mealdb:1',
            'name': 'Sayur',
            'ingredients': ['Bayam'],
            'extra': 'drop-me',
          },
        ],
        'unexpected': 'drop-me',
      }),
      200,
    ),
  );
  final offline = MockClient(
    (_) async => throw http.ClientException('Offline'),
  );

  test(
    'offline reads only the last validated public recipes for the same server',
    () async {
      final store = _MemoryCatalogCache();
      final live = await http.runWithClient(
        () => loadPlannerCatalog(baseUrl: server, cache: store),
        () => online,
      );
      expect(live.fromCache, isFalse);
      expect(store.values.values.single, isNot(contains('drop-me')));

      final cached = await http.runWithClient(
        () => loadPlannerCatalog(baseUrl: '$server/', cache: store),
        () => offline,
      );
      expect(cached.fromCache, isTrue);
      expect(cached.recipes.single.name, 'Sayur');
      expect(cached.recipes.single.ingredients, ['Bayam']);
      await expectLater(
        http.runWithClient(
          () => loadPlannerCatalog(
            baseUrl: 'http://localhost:8000',
            cache: store,
          ),
          () => offline,
        ),
        throwsA(isA<http.ClientException>()),
      );

      final refreshed = await http.runWithClient(
        () => loadPlannerCatalog(baseUrl: server, cache: store),
        () => MockClient((_) async => http.Response('{"recipes":[]}', 200)),
      );
      expect(refreshed.fromCache, isFalse);
      final empty = await http.runWithClient(
        () => loadPlannerCatalog(baseUrl: server, cache: store),
        () => offline,
      );
      expect(empty.fromCache, isTrue);
      expect(empty.recipes, isEmpty);
    },
  );

  test('ignores a corrupt cache and still displays a live response when storage fails', () async {
    final store = _MemoryCatalogCache();
    Future<PlannerCatalog> load(http.Client client) => http.runWithClient(
      () => loadPlannerCatalog(baseUrl: server, cache: store),
      () => client,
    );
    await load(online);
    store.values[store.values.keys.single] = 'corrupt';
    await expectLater(load(offline), throwsA(isA<http.ClientException>()));

    store.unavailable = true;
    expect((await load(online)).recipes.single.name, 'Sayur');
    await expectLater(load(offline), throwsA(isA<http.ClientException>()));
  });
}
