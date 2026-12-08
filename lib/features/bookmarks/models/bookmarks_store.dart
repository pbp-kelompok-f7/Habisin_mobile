import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:habisin_mobile/features/auth/services/auth_service.dart';
import 'package:habisin_mobile/features/bookmarks/models/bookmark_category.dart';
import 'package:habisin_mobile/features/bookmarks/services/bookmarks_api.dart';
import 'package:habisin_mobile/shared/models/recipe.dart';

export 'package:habisin_mobile/features/bookmarks/models/bookmark_category.dart';
export 'package:habisin_mobile/features/bookmarks/services/bookmarks_api.dart'
    show BookmarkException;

class BookmarksStore extends ChangeNotifier {
  BookmarksStore(this.categories) : _api = null;

  BookmarksStore.connected() : _api = BookmarksApi(), categories = [] {
    _changeAccount();
    AuthService.instance.addListener(_changeAccount);
  }

  factory BookmarksStore.sample() => BookmarksStore(_guestCategories());

  static List<BookmarkCategory> _guestCategories() => [
    BookmarkCategory('Siap dimasak', [sampleRecipes[0], sampleRecipes[1]]),
    BookmarkCategory('Sarapan', [sampleRecipes[2]]),
    BookmarkCategory('Makan siang'),
  ];

  static const maxNameLength = 40;
  final List<BookmarkCategory> categories;
  final BookmarksApi? _api;
  String? _token;
  int _session = 0;
  int get session => _session;
  bool _opened = false;
  bool _loaded = false;
  bool saving = false;
  String? loadError;
  Future<void>? _pendingLoad;
  bool get loading => _pendingLoad != null;
  bool get ready => _token == null || _loaded;

  void _changeAccount() {
    _session++;
    _token = AuthService.instance.token;
    _pendingLoad = null;
    _loaded = false;
    saving = false;
    loadError = null;
    categories.clear();
    if (_token == null) categories.addAll(_guestCategories());
    notifyListeners();
    if (_opened && _token != null) unawaited(load());
  }

  Future<void> load({bool refresh = false}) {
    _opened = true;
    final token = _token;
    if (token == null || saving || (_loaded && !refresh)) return Future.value();
    final pending = _pendingLoad;
    if (pending != null) return pending;
    loadError = null;
    _pendingLoad = _fetch(token, _session);
    notifyListeners();
    return _pendingLoad!;
  }

  Future<void> _fetch(String token, int session) async {
    try {
      final result = await _api!.categories(token);
      if (session == _session) {
        categories
          ..clear()
          ..addAll(result);
        _loaded = true;
      }
    } on Exception catch (error) {
      if (session == _session) {
        _loaded = false;
        loadError = error is BookmarkException
            ? error.message
            : 'Daftar bookmark belum bisa dimuat.';
      }
    } finally {
      if (session == _session) {
        _pendingLoad = null;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    if (_api != null) AuthService.instance.removeListener(_changeAccount);
    _session++;
    super.dispose();
  }

  String? validateName(String name, {BookmarkCategory? editing}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Nama kategori wajib diisi.';
    if (trimmed.length > maxNameLength) {
      return 'Nama kategori maksimal $maxNameLength karakter.';
    }
    final taken = categories.any(
      (category) =>
          category != editing &&
          category.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (taken) return 'Kategori "$trimmed" sudah ada.';
    return null;
  }

  bool isSaved(MealRecipe recipe, {bool initial = false}) =>
      ready ? categories.any((c) => c.contains(recipe)) : initial;

  Future<T> _write<T>(
    Future<T> Function(String? token) remote,
    void Function(T result) apply,
  ) async {
    if (!ready || loading || saving) {
      throw const BookmarkException('Tunggu hingga bookmark selesai dimuat.');
    }
    final session = _session;
    saving = true;
    notifyListeners();
    try {
      final result = await remote(_token);
      if (session != _session) {
        throw const BookmarkException(
          'Akun telah berubah. Buka kembali bookmark.',
        );
      }
      apply(result);
      return result;
    } finally {
      if (session == _session) {
        saving = false;
        notifyListeners();
      }
    }
  }

  void _requireCategory(BookmarkCategory category) {
    if (!categories.contains(category)) {
      throw const BookmarkException(
        'Daftar kategori berubah. Buka kembali bookmark.',
      );
    }
  }

  Future<void> saveTo(MealRecipe recipe, Set<BookmarkCategory> chosen) async {
    chosen.forEach(_requireCategory);
    await _write<void>(
      (token) async {
        if (token != null) {
          await _api!.saveTo(
            token,
            recipe,
            chosen.map((category) => category.id!),
          );
        }
      },
      (_) {
        for (final category in categories) {
          category.recipes.removeWhere((r) => r.id == recipe.id);
          if (chosen.contains(category)) category.recipes.insert(0, recipe);
        }
      },
    );
  }

  Future<BookmarkCategory> create(String name) => _write(
    (token) async => token == null
        ? BookmarkCategory(name.trim())
        : await _api!.create(token, name.trim()),
    categories.add,
  );

  Future<void> rename(BookmarkCategory category, String name) async {
    _requireCategory(category);
    await _write<void>((token) async {
      if (token != null) await _api!.rename(token, category.id!, name.trim());
    }, (_) => category.name = name.trim());
  }

  Future<void> delete(BookmarkCategory category) async {
    _requireCategory(category);
    await _write<void>((token) async {
      if (token != null) await _api!.delete(token, category.id!);
    }, (_) => categories.remove(category));
  }

  Future<void> removeRecipe(
    BookmarkCategory category,
    MealRecipe recipe,
  ) async {
    _requireCategory(category);
    await _write<void>((token) async {
      if (token != null) await _api!.removeRecipe(token, category.id!, recipe);
    }, (_) => category.recipes.removeWhere((r) => r.id == recipe.id));
  }
}
