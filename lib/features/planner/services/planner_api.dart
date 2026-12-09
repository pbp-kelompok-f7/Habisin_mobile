import 'dart:async';
import 'dart:convert';

import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/planner/models/weekly_plan.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';
import 'package:http/http.dart' as http;

class PlannerApiException implements Exception {
  const PlannerApiException(this.message, {this.requiresLogin = false});

  final String message;
  final bool requiresLogin;

  @override
  String toString() => message;
}

class PlannerApi {
  static String _date(DateTime day) => day.toIso8601String().split('T').first;

  static Uri _slotUrl(DateTime date, MealSlot slot) => ApiConfig.endpoint(
    '/api/meals-planner/menu/${_date(date)}/${slot.name}/',
  );

  Future<WeeklyPlan> loadWeek(DateTime monday) {
    final url = ApiConfig.endpoint('/api/meals-planner/week/')
        .replace(queryParameters: {'week': _date(monday)});
    return _request(monday, (headers) => http.get(url, headers: headers));
  }

  Future<WeeklyPlan> setMeal(DateTime date, MealSlot slot, MealRecipe recipe) {
    return _request(
      date,
      (headers) => http.put(
        _slotUrl(date, slot),
        headers: headers,
        body: jsonEncode({'recipe': recipe.id}),
      ),
    );
  }

  Future<WeeklyPlan> removeMeal(DateTime date, MealSlot slot) {
    return _request(
      date,
      (headers) => http.delete(_slotUrl(date, slot), headers: headers),
    );
  }

  Future<WeeklyPlan> _request(
    DateTime date,
    Future<http.Response> Function(Map<String, String>) send,
  ) async {
    final auth = AuthService.instance;
    if (!auth.isLoggedIn) {
      throw const PlannerApiException('Log in to access your meal plan.');
    }

    final http.Response response;
    try {
      response = await send(auth.headers).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const PlannerApiException(
        'The server is not responding. Try again.',
      );
    } on http.ClientException {
      throw const PlannerApiException(
        'Could not connect to the server. Try again.',
      );
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const PlannerApiException(
        'Login session is invalid. Please log in again.',
        requiresLogin: true,
      );
    }
    if (response.statusCode == 400) {
      throw const PlannerApiException('This date or recipe is unavailable.');
    }
    if (response.statusCode != 200) {
      throw const PlannerApiException(
        'The server failed to process the meal plan. Try again.',
      );
    }

    final monday = DateTime(date.year, date.month, date.day - date.weekday + 1);
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic> || data['week'] != _date(monday)) {
        throw const FormatException('Week in response does not match.');
      }
      return WeeklyPlan.fromJson(data);
    } on FormatException {
      throw const PlannerApiException('Invalid weekly plan response.');
    }
  }
}
