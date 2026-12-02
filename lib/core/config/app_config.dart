/// App-wide configuration values.
///
/// The API base URL is injected at build time via `--dart-define`:
///
///   flutter build appbundle --release \
///     --dart-define=API_BASE_URL=https://janna.af-devops.xyz/api
///
/// For development, pass the local Laragon host instead — see README §3.
class AppConfig {
  AppConfig._();

  /// Production fallback used when no `--dart-define=API_BASE_URL=...` is
  /// provided. Intentionally points at the public HTTPS backend so a release
  /// build that forgets the flag still ships a working app instead of a
  /// localhost URL Google Play reviewers cannot reach.
  static const String defaultApiBaseUrl =
      'https://janna.af-devops.xyz/api';

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: defaultApiBaseUrl,
  );

  /// Public privacy policy page (served by the Laravel backend).
  static const String privacyPolicyUrl = 'https://janna.af-devops.xyz/privacy-policy';

  /// Returns true when [url] is acceptable for a release build: HTTPS and not
  /// a loopback / emulator / `.test` development host.
  static bool isProductionSafeUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    return !(host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '10.0.2.2' ||
        host.endsWith('.test') ||
        host.endsWith('.local'));
  }

  static const String appName = 'Janna October Services';
  static const Duration networkTimeout = Duration(seconds: 20);
}
