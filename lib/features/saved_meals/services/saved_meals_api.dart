import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:http/http.dart' as http;

import '../models/saved_meal.dart';
import 'saved_meals_endpoints.dart';

/// Exception thrown when a Saved Meals API request fails or returns an error.
class SavedMealsApiException implements Exception {
  final String message;
  final int? statusCode;

  const SavedMealsApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Response payload returned by create/complete/update meal mutations.
class SavedMealMutationResult {
  final SavedMeal meal;
  final SavedMealsMetrics metrics;

  const SavedMealMutationResult({
    required this.meal,
    required this.metrics,
  });

  factory SavedMealMutationResult.fromJson(Map<String, dynamic> json) {
    final rawMeal = json['meal'];
    if (rawMeal is! Map<String, dynamic>) {
      throw const FormatException('Invalid meal response payload.');
    }
    final rawMetrics = json['metrics'];
    final metrics = rawMetrics is Map<String, dynamic>
        ? SavedMealsMetrics.fromJson(rawMetrics)
        : const SavedMealsMetrics.empty();
    return SavedMealMutationResult(
      meal: SavedMeal.fromJson(rawMeal),
      metrics: metrics,
    );
  }
}

/// Response payload returned by `DELETE /saved-meals/api/history/<meal_id>/`
/// or `DELETE /saved-meals/api/meals/<meal_id>/`.
/// Response payload returned by `DELETE /saved-meals/api/history/<meal_id>/`.
class DeleteMealResult {
  final int deletedId;
  final SavedMealsMetrics metrics;

  const DeleteMealResult({
    required this.deletedId,
    required this.metrics,
  });

  factory DeleteMealResult.fromJson(Map<String, dynamic> json) {
    final rawMetrics = json['metrics'];
    final metrics = rawMetrics is Map<String, dynamic>
        ? SavedMealsMetrics.fromJson(rawMetrics)
        : const SavedMealsMetrics.empty();
    return DeleteMealResult(
      deletedId: (json['deleted_id'] as num?)?.toInt() ?? 0,
      metrics: metrics,
    );
  }
}

/// Response payload returned by `POST /saved-meals/api/meals/from-recipe/<recipe_id>/`.
class AddFromRecipeResult {
  final bool created;
  final SavedMeal meal;

  const AddFromRecipeResult({
    required this.created,
    required this.meal,
  });

  factory AddFromRecipeResult.fromJson(Map<String, dynamic> json) {
    final rawMeal = json['meal'];
    if (rawMeal is! Map<String, dynamic>) {
      throw const FormatException('Invalid meal response payload.');
    }
    return AddFromRecipeResult(
      created: (json['created'] as bool?) ?? false,
      meal: SavedMeal.fromJson(rawMeal),
    );
  }
}

/// Broadcasts saved-meal additions/removals (e.g. from "Cook this recipe")
/// so `SavedMealsPage` updates immediately without modifying `MainShell`.
class SavedMealsSync extends ChangeNotifier {
  SavedMealsSync._();
  static final SavedMealsSync instance = SavedMealsSync._();

  SavedMeal? _lastAdded;
  int? _lastRemovedId;
  bool _refreshRequested = false;

  SavedMeal? get lastAdded => _lastAdded;
  int? get lastRemovedId => _lastRemovedId;
  bool get refreshRequested => _refreshRequested;

  void notifyAdded(SavedMeal meal, {bool shouldRefresh = false}) {
    _lastAdded = meal;
    _lastRemovedId = null;
    _refreshRequested = shouldRefresh;
    notifyListeners();
  }

  void notifyRemoved(int mealId, {bool shouldRefresh = false}) {
    _lastAdded = null;
    _lastRemovedId = mealId;
    _refreshRequested = shouldRefresh;
    notifyListeners();
  }

  void reset() {
    _lastAdded = null;
    _lastRemovedId = null;
    _refreshRequested = false;
  }
}

/// Async HTTP client for the Django REST Framework Saved Meals & History API.
class SavedMealsApi {
  static const Duration _timeout = Duration(seconds: 15);

  SavedMealsApi({
    http.Client? client,
    this.baseUrl,
    String? Function()? tokenProvider,
  })  : _client = client ?? http.Client(),
        _tokenProvider = tokenProvider ?? (() => AuthService.instance.token);

  final http.Client _client;
  final String? baseUrl;
  final String? Function() _tokenProvider;

  Map<String, String> _headers({bool jsonBody = false}) {
    final token = _tokenProvider()?.trim();
    return {
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final base = ApiConfig.endpoint(path, baseUrl: baseUrl);
    if (queryParameters == null) return base;
    final filtered = <String, String>{
      for (final entry in queryParameters.entries)
        if (entry.value.trim().isNotEmpty) entry.key: entry.value.trim(),
    };
    if (filtered.isEmpty) return base;
    return base.replace(queryParameters: filtered);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on SavedMealsApiException {
      rethrow;
    } on Exception {
      throw const SavedMealsApiException(
        'Could not connect to the server. Please try again.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(
    http.Response response, {
    required Set<int> expectedStatuses,
    required String fallbackError,
  }) {
    if (!expectedStatuses.contains(response.statusCode)) {
      throw SavedMealsApiException(
        _parseErrorMessage(response, fallbackError),
        statusCode: response.statusCode,
      );
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const FormatException('Unexpected JSON root.');
    } on FormatException {
      throw SavedMealsApiException(
        'Invalid response format from server.',
        statusCode: response.statusCode,
      );
    }
  }

  static String _parseErrorMessage(http.Response response, String fallback) {
    if (response.statusCode == 401 || response.statusCode == 403) {
      return 'Your session has expired. Please log in again.';
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];
        if (detail is String && detail.trim().isNotEmpty) {
          return detail.trim();
        }
        final messages = <String>[];
        for (final entry in decoded.entries) {
          final value = entry.value;
          if (value is List) {
            for (final item in value) {
              messages.add('${entry.key}: $item');
            }
          } else if (value != null) {
            messages.add('${entry.key}: $value');
          }
        }
        if (messages.isNotEmpty) {
          return messages.join('\n');
        }
      }
    } on Exception {
      // Fall back to default error message below.
    }
    return fallback;
  }

  /// `GET /saved-meals/api/overview/`
  Future<SavedMealsOverview> fetchOverview({
    String query = '',
    String timeFilter = '',
    String calorieFilter = '',
  }) async {
    final uri = _uri(
      SavedMealsEndpoints.overview,
      {
        'q': query,
        'time_filter': timeFilter,
        'calorie_filter': calorieFilter,
      },
    );
    final response = await _send(
      () => _client.get(uri, headers: _headers()),
    );
    final body = _decodeResponse(
      response,
      expectedStatuses: const {200},
      fallbackError: 'Failed to load saved meals.',
    );
    return SavedMealsOverview.fromJson(body);
  }

  /// `POST /saved-meals/api/meals/`
  Future<SavedMealMutationResult> createSavedMeal({
    required String recipeName,
    int? recipeId,
    String ingredients = '',
    int cookingTimeMinutes = 30,
    int portionsSaved = 1,
    int? caloriesKcal,
    int? proteinGrams,
    String? imageUrl,
    String notes = '',
  }) async {
    final uri = _uri(SavedMealsEndpoints.meals);
    final trimmedImage = imageUrl?.trim() ?? '';
    final payload = <String, dynamic>{
      'recipe_id': ?recipeId,
      'recipe_name': recipeName.trim(),
      'ingredients': ingredients.trim(),
      'cooking_time_minutes': cookingTimeMinutes,
      'portions_saved': portionsSaved,
      'calories_kcal': ?caloriesKcal,
      'protein_grams': ?proteinGrams,
      if (trimmedImage.startsWith('http://') ||
          trimmedImage.startsWith('https://'))
        'image_url': trimmedImage,
      if (notes.trim().isNotEmpty) 'notes': notes.trim(),
    };
    final response = await _send(
      () => _client.post(
        uri,
        headers: _headers(jsonBody: true),
        body: jsonEncode(payload),
      ),
    );
    final body = _decodeResponse(
      response,
      expectedStatuses: const {200, 201},
      fallbackError: 'Failed to save meal.',
    );
    return SavedMealMutationResult.fromJson(body);
  }

  /// `POST /saved-meals/api/meals/from-recipe/<recipe_id>/`
  Future<AddFromRecipeResult> addFromRecipe(int recipeId) async {
    final uri = _uri(SavedMealsEndpoints.addFromRecipe(recipeId));
    final response = await _send(
      () => _client.post(uri, headers: _headers()),
    );
    final body = _decodeResponse(
      response,
      expectedStatuses: const {200, 201},
      fallbackError: 'Failed to add recipe to saved meals.',
    );
    return AddFromRecipeResult.fromJson(body);
  }

  /// `POST /saved-meals/api/meals/<meal_id>/complete/`
  Future<SavedMealMutationResult> markMealDone(
    int mealId, {
    int? portionsSaved,
    String? notes,
  }) async {
    final uri = _uri(SavedMealsEndpoints.markMealDone(mealId));
    final payload = <String, dynamic>{
      'portions_saved': ?portionsSaved,
      if (notes != null) 'notes': notes.trim(),
    };
    final response = await _send(
      () => _client.post(
        uri,
        headers: _headers(jsonBody: true),
        body: jsonEncode(payload),
      ),
    );
    final body = _decodeResponse(
      response,
      expectedStatuses: const {200},
      fallbackError: 'Failed to mark meal as cooked.',
    );
    return SavedMealMutationResult.fromJson(body);
  }

  /// `PATCH /saved-meals/api/history/<meal_id>/`
  Future<SavedMealMutationResult> updateHistoryNote(
    int mealId,
    String notes, {
    int? portionsSaved,
  }) async {
    final uri = _uri(SavedMealsEndpoints.historyDetail(mealId));
    final payload = <String, dynamic>{
      'notes': notes.trim(),
      'portions_saved': ?portionsSaved,
    };
    final response = await _send(
      () => _client.patch(
        uri,
        headers: _headers(jsonBody: true),
        body: jsonEncode(payload),
      ),
    );
    final body = _decodeResponse(
      response,
      expectedStatuses: const {200},
      fallbackError: 'Failed to update history notes.',
    );
    return SavedMealMutationResult.fromJson(body);
  }

  /// `DELETE /saved-meals/api/meals/<meal_id>/`
  Future<DeleteMealResult> deleteSavedMeal(int mealId) async {
    final uri = _uri(SavedMealsEndpoints.mealDetail(mealId));
    final response = await _send(
      () => _client.delete(uri, headers: _headers()),
    );
    final body = _decodeResponse(
      response,
      expectedStatuses: const {200},
      fallbackError: 'Failed to delete saved meal.',
    );
    return DeleteMealResult.fromJson(body);
  }

  /// `DELETE /saved-meals/api/history/<meal_id>/`
  Future<DeleteMealResult> deleteHistoryMeal(int mealId) async {
    final uri = _uri(SavedMealsEndpoints.historyDetail(mealId));
    final response = await _send(
      () => _client.delete(uri, headers: _headers()),
    );
    final body = _decodeResponse(
      response,
      expectedStatuses: const {200},
      fallbackError: 'Failed to delete history entry.',
    );
    return DeleteMealResult.fromJson(body);
  }
}
