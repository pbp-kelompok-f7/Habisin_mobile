import 'package:web/web.dart' as web;

class PlannerCatalogCache {
  const PlannerCatalogCache();

  Future<String?> read(String key) async =>
      web.window.localStorage.getItem(key);
  Future<void> write(String key, String json) async {
    web.window.localStorage.setItem(key, json);
  }
}
