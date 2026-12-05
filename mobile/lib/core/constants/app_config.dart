class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'TAQM_API_BASE_URL',
    defaultValue: 'https://taqm.runasp.net/api/v1',
  );

  static const String googleServerClientId = String.fromEnvironment(
    'TAQM_GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  static String resolveImageUrl(String urlOrPath) {
    if (urlOrPath.isEmpty) return '';
    if (urlOrPath.startsWith('http://') || urlOrPath.startsWith('https://')) {
      return urlOrPath;
    }
    final rootUri = Uri.parse(apiBaseUrl);
    final origin = '${rootUri.scheme}://${rootUri.authority}';
    final cleanPath = urlOrPath.startsWith('/') ? urlOrPath : '/$urlOrPath';
    return '$origin$cleanPath';
  }
}
