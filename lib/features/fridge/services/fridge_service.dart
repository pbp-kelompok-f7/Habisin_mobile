import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/fridge/models/fridge_item.dart';
import 'package:habisin_mobile/shared/config/api_config.dart';
import 'package:http/http.dart' as http;

class FridgeService extends ChangeNotifier {
  FridgeService._() {
    AuthService.instance.addListener(_onAuthChanged);
  }
  static final FridgeService instance = FridgeService._();

  final List<FridgeItem> _items = [];
  bool isLoading = false;

  List<FridgeItem> get items => List.unmodifiable(_items);
  String? errorMessage;

  Map<String, String> get _headers => AuthService.instance.headers;

  Uri _endpoint([String suffix = '']) =>
      ApiConfig.endpoint('/api/fridge/items/$suffix');

  void _onAuthChanged() {
    if (!AuthService.instance.isLoggedIn) {
      clear();
    }
  }

  List<FridgeItem> itemsIn(
    FridgeSpace space, {
    String query = '',
    bool ascending = true,
  }) {
    final q = query.trim().toLowerCase();
    final list =
        _items
            .where((i) => i.space == space && i.name.toLowerCase().contains(q))
            .toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    return ascending ? list : list.reversed.toList();
  }

  int countIn(FridgeSpace space) =>
      _items.where((i) => i.space == space).length;

  void clear() {
    _items.clear();
    errorMessage = null;
    notifyListeners();
  }

  Future<void> fetchAll() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final res = await http
          .get(_endpoint(), headers: _headers)
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final List<dynamic> rawList = decoded is List
            ? decoded
            : (decoded is Map<String, dynamic> && decoded['results'] is List
                  ? decoded['results'] as List<dynamic>
                  : []);
        _items
          ..clear()
          ..addAll(
            rawList.map((e) => FridgeItem.fromJson(e as Map<String, dynamic>)),
          );
      } else {
        errorMessage = AuthService.parseErrors(res, 'Failed to load items.');
      }
    } on Exception {
      errorMessage = 'Could not connect to the server. Try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> add(FridgeItem item) async {
    final http.Response res;
    try {
      res = await http
          .post(_endpoint(), headers: _headers, body: jsonEncode(item.toJson()))
          .timeout(const Duration(seconds: 15));
    } on Exception {
      throw Exception('Could not connect to the server. Try again.');
    }

    if (res.statusCode == 201) {
      final created = FridgeItem.fromJson(
        jsonDecode(res.body) as Map<String, dynamic>,
      );
      _items.add(created);
      notifyListeners();
      return;
    }

    throw Exception(AuthService.parseErrors(res, 'Failed to add item.'));
  }

  Future<void> update(FridgeItem item) async {
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index == -1) return;

    final http.Response res;
    try {
      res = await http
          .patch(
            _endpoint('${item.id}/'),
            headers: _headers,
            body: jsonEncode(item.toJson()),
          )
          .timeout(const Duration(seconds: 15));
    } on Exception {
      throw Exception('Could not connect to the server. Try again.');
    }

    if (res.statusCode == 200) {
      final updated = FridgeItem.fromJson(
        jsonDecode(res.body) as Map<String, dynamic>,
      );
      _items[index] = updated;
      notifyListeners();
      return;
    }

    throw Exception(AuthService.parseErrors(res, 'Failed to update item.'));
  }

  Future<void> remove(String id) async {
    final index = _items.indexWhere((i) => i.id == id);
    if (index == -1) return;

    final backup = _items[index];
    _items.removeAt(index);
    notifyListeners();

    try {
      final res = await http
          .delete(_endpoint('$id/'), headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 204 && res.statusCode != 200) {
        _items.insert(index, backup);
        notifyListeners();
      }
    } on Exception {
      _items.insert(index, backup);
      notifyListeners();
    }
  }

  Future<void> restore(FridgeItem item) async {
    await add(item);
  }
}
