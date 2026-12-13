class EnvironmentSettings {
  const EnvironmentSettings({
    this.baseUrl = const String.fromEnvironment(
      'BASE_URL',
      defaultValue: 'https://url-shortener-server.onrender.com/api',
    ),
    this.isProduction = const bool.fromEnvironment('IS_PRODUCTION'),
    this.faviconProxy = const String.fromEnvironment(
      'FAVICON_PROXY',
      defaultValue: 'https://www.google.com/s2/favicons',
    ),
  });

  final String baseUrl;
  final bool isProduction;
  final String faviconProxy;
}
