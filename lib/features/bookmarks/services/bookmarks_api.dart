import 'dart:async';
import 'dart:convert';

import 'package:habisin_mobile/features/bookmarks/models/bookmark_category.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:http/http.dart' as http;

class BookmarkException implements Exception {
  const BookmarkException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BookmarksApi {
  Future<dynamic> _request(
    String token,
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? query,
  }) async {
    final uri = ApiConfig.endpoint('/api/bookmarks/$path')
        .replace(queryParameters: query);
    final headers = {
      'Authorization': 'Token $token',
      'Content-Type': 'application/json',
    };
    final payload = body == null ? null : jsonEncode(body);
    final http.Response response;
    try {
      response = await (switch (method) {
        'GET' => http.get(uri, headers: headers),
        'POST' => http.post(uri, headers: headers, body: payload),
        'PUT' => http.put(uri, headers: headers, body: payload),
        'DELETE' => http.delete(uri, headers: headers),
        _ => throw ArgumentError.value(method),
      }).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const BookmarkException('Server belum merespons. Coba lagi.');
    } on http.ClientException {
      throw const BookmarkException(
        'Tidak bisa terhubung ke server. Coba lagi.',
      );
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const BookmarkException('Sesi berakhir. Silakan masuk kembali.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const BookmarkException(
        'Bookmark tidak dapat diproses. Coba lagi.',
      );
    }
    if (response.statusCode == 204) return null;
    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<List<BookmarkCategory>> categories(String token) async {
    final rows = await _request(token, 'GET', 'categories/') as List;
    return Future.wait(
      rows.cast<Map<String, dynamic>>().map((row) async {
        final category = BookmarkCategory.fromJson(row);
        if (row['recipe_count'] == 0) return category;
        var page = 1;
        while (true) {
          final data = await _request(
            token,
            'GET',
            'categories/${category.id}/recipes/',
            query: {'page': '$page'},
          ) as Map<String, dynamic>;
          for (final item
              in (data['recipes'] as List).cast<Map<String, dynamic>>()) {
            category.recipes.add(
              MealRecipe.fromJson({
                'id': (item['id'] as int).toString(),
                'name': item['name'],
                'ingredients': item['ingredients'],
                'image_url': item['image'],
              }),
            );
          }
          if (data['has_next'] != true) break;
          page++;
        }
        return category;
      }),
    );
  }

  Future<BookmarkCategory> create(String token, String name) async =>
      BookmarkCategory.fromJson(
        await _request(token, 'POST', 'categories/', body: {'name': name})
            as Map<String, dynamic>,
      );

  Future<void> rename(String token, int id, String name) async {
    await _request(token, 'PUT', 'categories/$id/', body: {'name': name});
  }

  Future<void> delete(String token, int id) async {
    await _request(token, 'DELETE', 'categories/$id/');
  }

  Future<void> saveTo(
    String token,
    MealRecipe recipe,
    Iterable<int> ids,
  ) async {
    final id = int.tryParse(recipe.id);
    if (id == null || id < 1) {
      throw const BookmarkException('ID resep tidak tersedia.');
    }
    final categoryIds = ids.toList();
    final response = await _request(
      token,
      'PUT',
      'recipes/$id/categories/',
      body: {'category_ids': categoryIds},
    ) as Map<String, dynamic>;
    if (response['bookmarked'] != categoryIds.isNotEmpty) {
      throw const BookmarkException(
        'Daftar bookmark sudah berubah. Buka kembali untuk memuat ulang.',
      );
    }
  }

  Future<void> removeRecipe(
    String token,
    int category,
    MealRecipe recipe,
  ) async {
    await _request(
      token,
      'DELETE',
      'categories/$category/recipes/${recipe.id}/',
    );
  }
}
