import 'dart:convert';

import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:http/http.dart' as http;

import 'comment.dart';

Uri _resolveCommentsBase(String? rawUrl) {
  final trimmed = (rawUrl ?? '').trim().replaceAll(RegExp(r'/+$'), '');
  if (trimmed.endsWith('/api/comments') || trimmed.endsWith('/comments/api')) {
    return Uri.parse('$trimmed/');
  }
  return ApiConfig.endpoint(
    '/api/comments/',
    baseUrl: trimmed.isEmpty ? null : trimmed,
  );
}

Map<String, String> _headers({String? token, bool jsonBody = false}) {
  return {
    'Accept': 'application/json',
    if (jsonBody) 'Content-Type': 'application/json',
    if (token != null && token.trim().isNotEmpty)
      'Authorization': 'Token ${token.trim()}',
  };
}

String _extractErrorMessage(http.Response response, String fallback) {
  try {
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is Map) {
      if (body['detail'] is String) return body['detail'] as String;
      if (body['error'] is String) return body['error'] as String;
      final contentErrors = body['content'];
      if (contentErrors is List && contentErrors.isNotEmpty) {
        return contentErrors.first.toString();
      }
    }
  } on Exception {
    // Ignore parse errors and return fallback.
  }
  return fallback;
}

Future<List<RecipeComment>> fetchRecipeComments(
  String? baseUrl,
  int recipeId, {
  String? token,
  http.Client? client,
}) async {
  final base = _resolveCommentsBase(baseUrl);
  final endpoint = base.resolve('recipes/$recipeId/');
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .get(endpoint, headers: _headers(token: token))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw http.ClientException(
        _extractErrorMessage(response, 'Comments are unavailable.'),
        endpoint,
      );
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map || body['comments'] is! List) {
      throw const FormatException('Invalid comment list format.');
    }
    return [
      for (final item in body['comments'] as List)
        if (item is Map<String, dynamic>)
          RecipeComment.fromJson(item)
        else
          throw const FormatException('Invalid comment format.'),
    ];
  } finally {
    if (client == null) httpClient.close();
  }
}

Future<RecipeComment> postRecipeComment(
  String? baseUrl,
  int recipeId,
  String content, {
  required String token,
  http.Client? client,
}) async {
  final base = _resolveCommentsBase(baseUrl);
  final endpoint = base.resolve('recipes/$recipeId/');
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .post(
          endpoint,
          headers: _headers(token: token, jsonBody: true),
          body: jsonEncode({'content': content}),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw http.ClientException(
        _extractErrorMessage(response, 'Failed to send comment.'),
        endpoint,
      );
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is Map<String, dynamic>) {
      final nested = body['comment'];
      if (nested is Map<String, dynamic>) {
        return RecipeComment.fromJson(nested);
      }
      return RecipeComment.fromJson(body);
    }
    throw const FormatException('Invalid comment response format.');
  } finally {
    if (client == null) httpClient.close();
  }
}

Future<RecipeComment> toggleCommentLike(
  String? baseUrl,
  int commentId, {
  required String token,
  http.Client? client,
}) async {
  final base = _resolveCommentsBase(baseUrl);
  final endpoint = base.resolve('$commentId/like/');
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .post(endpoint, headers: _headers(token: token))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw http.ClientException(
        _extractErrorMessage(response, 'Failed to update comment like.'),
        endpoint,
      );
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is Map<String, dynamic>) {
      final nested = body['comment'];
      if (nested is Map<String, dynamic>) {
        return RecipeComment.fromJson(nested);
      }
      return RecipeComment.fromJson(body);
    }
    throw const FormatException('Invalid like response format.');
  } finally {
    if (client == null) httpClient.close();
  }
}

Future<void> deleteRecipeComment(
  String? baseUrl,
  int commentId, {
  required String token,
  http.Client? client,
}) async {
  final base = _resolveCommentsBase(baseUrl);
  final endpoint = base.resolve('$commentId/');
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient
        .delete(endpoint, headers: _headers(token: token))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw http.ClientException(
        _extractErrorMessage(response, 'Failed to delete comment.'),
        endpoint,
      );
    }
  } finally {
    if (client == null) httpClient.close();
  }
}
