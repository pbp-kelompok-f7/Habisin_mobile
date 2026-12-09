import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/discovery/models/discovery.dart';
import 'package:habisin_mobile/features/recipe_detail/models/recipe_detail.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode);

  final int statusCode;

  @override
  String toString() => switch (statusCode) {
    401 || 403 => 'Your session has expired. Please log in again.',
    404 => 'Recipe not found.',
    _ => 'The server is having issues ($statusCode). Try again later.',
  };
}

class DiscoveryApi {
  DiscoveryApi({http.Client? client, this.baseUrl})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String? baseUrl;

  Future<RecipePage> getRecipes({
    String query = '',
    Iterable<String> ingredients = const [],
    int page = 1,
  }) async {
    final uri = ApiConfig.endpoint('/api/discovery/recipes/', baseUrl: baseUrl)
        .replace(
          queryParameters: {
            if (query.isNotEmpty) 'q': query,
            if (ingredients.isNotEmpty) 'ingredient': ingredients.toList(),
            'page': '$page',
          },
        );
    return RecipePage.fromJson(await _get(uri));
  }

  Future<RecipeDetail> getRecipeDetail(String id) async {
    final uri = ApiConfig.endpoint(
      '/api/discovery/recipes/$id/',
      baseUrl: baseUrl,
    );
    return RecipeDetail.fromJson(await _get(uri));
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final token = AuthService.instance.token;
    final response = await _client
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            if (token != null) 'Authorization': 'Token $token',
          },
        )
        .timeout(const Duration(seconds: 20));
    _ensureSuccess(response);
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw ApiException(response.statusCode);
  }
}

String describeError(Object? error) =>
    error is ApiException ? '$error' : 'Could not connect to the server.';
