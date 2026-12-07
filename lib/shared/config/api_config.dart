abstract final class ApiConfig {
  static const configuredBaseUrl = String.fromEnvironment('BASE_API_URL');
  static const _pwsUrl = 'https://risyad-athaya-habisin.pws.cs.ui.ac.id';

  static Uri endpoint(String path, {String? baseUrl}) {
    final configured = (baseUrl ?? configuredBaseUrl).trim();
    final server = configured.isEmpty ? _pwsUrl : configured;
    final root = server.replaceFirst(RegExp(r'/+$'), '');
    final route = path.replaceFirst(RegExp(r'^/+'), '');
    return Uri.parse('$root/$route');
  }
}
