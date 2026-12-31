/// Central build-time configuration for Trivo.
///
/// The user should never have to type a backend URL inside the app.
/// Pass these values at build time with `--dart-define`:
/// - `TRIVO_API_URL=https://trivo-api.vercel.app`
/// - `GOOGLE_CLIENT_ID=<your-ios-or-web-client-id>.apps.googleusercontent.com`
class TrivoConfig {
  TrivoConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'TRIVO_API_URL',
    defaultValue: '',
  );

  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue: '',
  );

  static bool get hasBundledBackend => apiBaseUrl.trim().isNotEmpty;
}
