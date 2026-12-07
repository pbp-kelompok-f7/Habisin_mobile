import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/services/cache/catalog_cache.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

typedef PlannerCatalog = ({List<MealRecipe> recipes, bool fromCache});

const _catalogPath = '/api/meals-planner/recipes/';

@visibleForTesting
PlannerCatalogCache? testPlannerCatalogCache;

Future<List<MealRecipe>> fetchPlannerRecipes([Uri? catalogUrl]) {
  return _fetchRecipes(catalogUrl ?? ApiConfig.endpoint(_catalogPath), {
    'Accept': 'application/json',
  });
}

Future<List<MealRecipe>> fetchSavedPlannerRecipes() async {
  final auth = AuthService.instance;
  if (!auth.isLoggedIn) {
    throw AuthException('Masuk untuk melihat resep tersimpan.');
  }
  return _fetchRecipes(
    ApiConfig.endpoint('/api/meals-planner/saved-recipes/'),
    {'Accept': 'application/json', ...auth.headers},
  );
}

Future<List<MealRecipe>> _fetchRecipes(
  Uri endpoint,
  Map<String, String> headers,
) async {
  final response = await http
      .get(endpoint, headers: headers)
      .timeout(const Duration(seconds: 8));
  if (response.statusCode != 200) {
    throw http.ClientException('Daftar resep tidak tersedia.', endpoint);
  }
  return _decodeCatalog(utf8.decode(response.bodyBytes));
}

List<MealRecipe> _decodeCatalog(String data) {
  final body = jsonDecode(data);
  if (body is! Map || body['recipes'] is! List) {
    throw const FormatException('Format katalog tidak sesuai.');
  }
  return [
    for (final item in body['recipes'] as List)
      if (item is Map<String, dynamic>)
        MealRecipe.fromJson(item)
      else
        throw const FormatException('Format resep tidak sesuai.'),
  ];
}

Future<PlannerCatalog> loadPlannerCatalog({
  String? baseUrl,
  PlannerCatalogCache? cache,
}) async {
  final storage =
      cache ?? testPlannerCatalogCache ?? const PlannerCatalogCache();
  final endpoint = ApiConfig.endpoint(_catalogPath, baseUrl: baseUrl);
  final key =
      'habisin-planner-v1-${sha256.convert(utf8.encode(endpoint.toString()))}';
  final List<MealRecipe> recipes;
  try {
    recipes = await fetchPlannerRecipes(endpoint);
  } on Exception {
    final cached = await _readCachedRecipes(storage, key);
    if (cached == null) rethrow;
    return (recipes: cached, fromCache: true);
  }

  final publicData = jsonEncode({
    'recipes': [
      for (final recipe in recipes)
        {
          'id': recipe.id,
          'name': recipe.name,
          'ingredients': recipe.ingredients,
          'image_url': recipe.imageUrl,
          'minutes': recipe.minutes,
        },
    ],
  });
  try {
    await storage.write(key, publicData);
  } catch (_) {
    // Browsers can disable storage. The live catalogue is still usable.
  }
  return (recipes: recipes, fromCache: false);
}

Future<List<MealRecipe>?> _readCachedRecipes(
  PlannerCatalogCache cache,
  String key,
) async {
  try {
    final saved = await cache.read(key);
    return saved == null ? null : _decodeCatalog(saved);
  } catch (_) {
    // Ignore a corrupt or inaccessible cache and propagate the request error.
    return null;
  }
}
