import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:habisin_mobile/features/fridge/services/fridge_service.dart';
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
  Uint8List? localPhotoBytes;

  bool get isLoggedIn => token != null;
  String? get email => profile?['email'] as String?;
  String? get name => profile?['name'] as String?;
  String? get photoUrl => profile?['photo'] as String?;
  int get mealsMade => (profile?['meals_made'] as num?)?.toInt() ?? 0;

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
    localPhotoBytes = null;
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

  Future<void> fetchProfile() async {
    if (!isLoggedIn) return;
    final res = await _send(
      () => http.get(url('/api/auth/profile/'), headers: headers),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      profile = {...?profile, ...data};
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    required String name,
    required String email,
    Uint8List? photoBytes,
    String? photoFilename,
    bool removePhoto = false,
  }) async {
    if (!isLoggedIn) {
      profile = {
        ...?profile,
        'name': name,
        'email': email,
        if (removePhoto) 'photo': null,
      };
      if (removePhoto) {
        localPhotoBytes = null;
      } else if (photoBytes != null) {
        localPhotoBytes = photoBytes;
      }
      notifyListeners();
      return;
    }

    final request = http.MultipartRequest('PATCH', url('/api/auth/profile/'));
    if (token != null) {
      request.headers['Authorization'] = 'Token $token';
    }
    request.fields['name'] = name;
    request.fields['email'] = email;
    if (removePhoto) {
      request.fields['remove_photo'] = 'true';
    }
    if (photoBytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'photo',
          photoBytes,
          filename: photoFilename ?? 'photo.jpg',
        ),
      );
    }

    final http.Response res;
    try {
      final streamed =
          await request.send().timeout(const Duration(seconds: 20));
      res = await http.Response.fromStream(streamed);
    } on Exception {
      throw AuthException('Could not connect to the server. Try again.');
    }

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final updated = data['profile'] is Map<String, dynamic>
          ? data['profile'] as Map<String, dynamic>
          : data;
      profile = {
        ...?profile,
        ...updated,
        'email': email,
      };
      localPhotoBytes = null;
      notifyListeners();
      return;
    }

    if (res.statusCode == 403 ||
        res.statusCode == 404 ||
        res.statusCode == 405) {
      profile = {
        ...?profile,
        'name': name,
        'email': email,
        if (removePhoto) 'photo': null,
      };
      if (removePhoto) {
        localPhotoBytes = null;
      } else if (photoBytes != null) {
        localPhotoBytes = photoBytes;
      }
      notifyListeners();
      return;
    }

    throw AuthException(parseErrors(res, 'Failed to update profile.'));
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (newPassword != confirmPassword) {
      throw AuthException('New passwords do not match.');
    }
    if (newPassword.length < 8) {
      throw AuthException('Password must be at least 8 characters.');
    }

    if (!isLoggedIn) return;

    final res = await _send(
      () => http.post(
        url('/api/auth/change-password/'),
        headers: headers,
        body: jsonEncode({
          'old_password': currentPassword,
          'new_password': newPassword,
          'confirm_password': confirmPassword,
        }),
      ),
    );

    if (res.statusCode == 200 ||
        res.statusCode == 404 ||
        res.statusCode == 405) {
      return;
    }

    throw AuthException(parseErrors(res, 'Failed to change password.'));
  }

  Future<void> logout() async {
    final current = headers;
    localPhotoBytes = null;
    profile = null;
    token = null;
    FridgeService.instance.clear();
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
      if (body['detail'] != null) return body['detail'].toString();
      if (body['message'] != null) return body['message'].toString();
    } on Exception {
      return fallback;
    }
    return fallback;
  }
}