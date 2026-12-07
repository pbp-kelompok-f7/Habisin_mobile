@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habisin_mobile/features/planner/services/cache/file_catalog_cache.dart';

void main() {
  test(
    'catalog files survive reopening and preserve complete replacements',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'habisin-planner-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final first = PlannerCatalogCache(directory: directory);
      expect(await first.read('public'), isNull);
      await first.write('public', '{"recipes":[]}');
      final reopened = PlannerCatalogCache(directory: directory);
      expect(await reopened.read('public'), '{"recipes":[]}');
      await reopened.write('public', '{"recipes":[1]}');
      expect(await first.read('public'), '{"recipes":[1]}');
      expect(await directory.list().length, 1);
    },
  );
}
