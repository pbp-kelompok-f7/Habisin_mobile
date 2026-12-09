import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:http/http.dart' as http;

const loginField = 'email';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AuthService extends ChangeNotifier {
  AuthService._();
  static final instance = AuthService._();

  String? _token;
  String? get token => _token;
  set token(String? value) {
    if (_token == value) return;
    _token = value;
    notifyListeners();
  }
  Map<String, dynamic>? profile;

  bool get isLoggedIn => token != null;
  String? get email => profile?['email'] as String?;
  String? get name => profile?['name'] as String?;

  Map<String, String> get headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Token $token',
      };

  Uri url(String path) => ApiConfig.endpoint(path);

  Future<void> login(String identifier, String password) async {
    final res = await _send(
      () => http.post(
        url('/api/auth/login/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({loginField: identifier, 'password': password}),
      ),
    );
    if (res.statusCode != 200) {
      throw AuthException(parseErrors(res, 'Incorrect email or password.'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    profile = data['profile'] as Map<String, dynamic>?;
    token = data['token'] as String?;
  }

  Future<void> register(Map<String, String> fields) async {
    final res = await _send(
      () => http.post(
        url('/api/auth/register/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(fields),
      ),
    );
    if (res.statusCode != 201) {
      throw AuthException(parseErrors(res, 'Registration failed.'));
    }
  }

  Future<void> logout() async {
    final current = headers;
    profile = null;
    token = null;
    await http
        .post(url('/api/auth/logout/'), headers: current)
        .then((_) {}, onError: (_) {});
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      return await call().timeout(const Duration(seconds: 15));
    } on Exception {
      throw AuthException('Could not connect to the server. Try again.');
    }
  }

  static String parseErrors(http.Response res, String fallback) {
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final errors = body['errors'] as Map<String, dynamic>?;
      final messages = errors?.values
          .expand((v) => v is List ? v : [v])
          .map((e) => e.toString())
          .toList();
      if (messages != null && messages.isNotEmpty) return messages.join('\n');
    } on Exception {
      return fallback;
    }
    return fallback;
  }
}
