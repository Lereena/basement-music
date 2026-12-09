class AppConfig {
  final String baseUrl;

  /// Public origin of the web app, used to build shareable links on mobile.
  /// On web the current origin is used instead (see `shareOrigin`).
  final String webUrl;

  const AppConfig({required this.baseUrl, required this.webUrl});
}
