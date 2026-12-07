import 'dart:async';

import 'package:habisin_mobile/features/planner/services/cache/catalog_cache.dart';
import 'package:habisin_mobile/features/planner/services/recipe_catalog.dart';

class _EmptyCatalogCache extends PlannerCatalogCache {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String json) async {}
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Normal widget tests run with a fake clock and must not read user files.
  testPlannerCatalogCache = _EmptyCatalogCache();
  await testMain();
}
