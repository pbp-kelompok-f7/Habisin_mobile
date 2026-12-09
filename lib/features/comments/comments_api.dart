import 'dart:convert';

import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:http/http.dart' as http;

import 'comment.dart';

Uri _resolveCommentsBase(String rawUrl) {
  final trimmed = rawUrl.trim().replaceAll(RegExp(r'/+$'), '');
  if (trimmed.endsWith('/api/comments') || trimmed.endsWith('/comments/api')) {
    return Uri.parse('$trimmed/');
  }
  return ApiConfig.endpoint('/api/comments/', baseUrl: rawUrl);
}

Map<String, String> _headers({String? token, bool jsonBody = false}) {
  return {
    'Accept': 'application/json',
    if (jsonBody) 'Content-Type': 'application/json',
    if (token != null && token.trim().isNotEmpty)
      'Authorization': 'Token ${token.trim()}',
  };
}

Future<List<RecipeComment>> fetchRecipeComments(
  String baseUrl,
  int recipeId, {
  String? token,
  http.Client? client,
}) async {
  final base = _resolveCommentsBase(baseUrl);
  final endpoint = base.resolve('recipes/$recipeId/');
  final httpClient = client ?? http.Client();
  final response = await httpClient
      .get(endpoint, headers: _headers(token: token))
      .timeout(const Duration(seconds: 8));
  if (response.statusCode != 200) {
    throw http.ClientException('Comments are unavailable.', endpoint);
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
}

Future<RecipeComment> postRecipeComment(
  String baseUrl,
  int recipeId,
  String content, {
  required String token,
  http.Client? client,
}) async {
  final base = _resolveCommentsBase(baseUrl);
  final endpoint = base.resolve('recipes/$recipeId/');
  final httpClient = client ?? http.Client();
  final response = await httpClient
      .post(
        endpoint,
        headers: _headers(token: token, jsonBody: true),
        body: jsonEncode({'content': content}),
      )
      .timeout(const Duration(seconds: 8));
  if (response.statusCode != 200 && response.statusCode != 201) {
    throw http.ClientException('Failed to send comment.', endpoint);
  }
  final body = jsonDecode(utf8.decode(response.bodyBytes));
  if (body is! Map || body['comment'] is! Map<String, dynamic>) {
    throw const FormatException('Invalid comment response format.');
  }
  return RecipeComment.fromJson(body['comment'] as Map<String, dynamic>);
}

Future<RecipeComment> toggleCommentLike(
  String baseUrl,
  int commentId, {
  required String token,
  http.Client? client,
}) async {
  final base = _resolveCommentsBase(baseUrl);
  final endpoint = base.resolve('$commentId/like/');
  final httpClient = client ?? http.Client();
  final response = await httpClient
      .post(endpoint, headers: _headers(token: token))
      .timeout(const Duration(seconds: 8));
  if (response.statusCode != 200) {
    throw http.ClientException('Failed to update comment like.', endpoint);
  }
  final body = jsonDecode(utf8.decode(response.bodyBytes));
  if (body is! Map || body['comment'] is! Map<String, dynamic>) {
    throw const FormatException('Invalid like response format.');
  }
  return RecipeComment.fromJson(body['comment'] as Map<String, dynamic>);
}

Future<void> deleteRecipeComment(
  String baseUrl,
  int commentId, {
  required String token,
  http.Client? client,
}) async {
  final base = _resolveCommentsBase(baseUrl);
  final endpoint = base.resolve('$commentId/');
  final httpClient = client ?? http.Client();
  final response = await httpClient
      .delete(endpoint, headers: _headers(token: token))
      .timeout(const Duration(seconds: 8));
  if (response.statusCode != 200 && response.statusCode != 204) {
    throw http.ClientException('Failed to delete comment.', endpoint);
  }
}
