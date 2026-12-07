export 'unsupported_catalog_cache.dart'
    if (dart.library.io) 'file_catalog_cache.dart'
    if (dart.library.js_interop) 'web_catalog_cache.dart';
