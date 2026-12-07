import 'dart:io';

class PlannerCatalogCache {
  const PlannerCatalogCache({this.directory});

  final Directory? directory;

  Directory get _directory {
    if (directory != null) return directory!;
    // Android and iOS give each app a private, disposable temporary directory.
    final env = Platform.environment;
    final home = env['HOME'];
    final String? base;
    if (Platform.isWindows) {
      base = env['LOCALAPPDATA'];
    } else if (Platform.isLinux) {
      base = env['XDG_CACHE_HOME'] ?? (home == null ? null : '$home/.cache');
    } else if (Platform.isMacOS) {
      base = home == null ? null : '$home/Library/Caches';
    } else {
      base = Directory.systemTemp.path;
    }
    return Directory('${base ?? Directory.systemTemp.path}/habisin/planner');
  }

  Future<String?> read(String key) async {
    final file = File('${_directory.path}/$key.json');
    return await file.exists() ? file.readAsString() : null;
  }

  Future<void> write(String key, String json) async {
    final root = await _directory.create(recursive: true);
    // Finish the write before replacing the last complete snapshot.
    final staging = await root.createTemp('write-');
    try {
      final file = await File('${staging.path}/catalog.json')
          .writeAsString(json);
      await file.rename('${root.path}/$key.json');
    } finally {
      await staging.delete(recursive: true);
    }
  }
}
