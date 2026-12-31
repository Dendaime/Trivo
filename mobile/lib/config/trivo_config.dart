/// Central build-time configuration for Trivo.
///
/// The user should never have to type a backend URL inside the app.
/// Both values can still be overridden at build time with `--dart-define`:
/// - `TRIVO_API_URL=https://trivo-api.vercel.app`
/// - `GOOGLE_CLIENT_ID=<your-ios-or-web-client-id>.apps.googleusercontent.com`
class TrivoConfig {
  TrivoConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'TRIVO_API_URL',
    defaultValue: 'https://trivo-backend.vercel.app',
  );

  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue:
        '922170795808-vo2o78ibohkcoe5tjb04r0esn1il022b.apps.googleusercontent.com',
  );

  static bool get hasBundledBackend => apiBaseUrl.trim().isNotEmpty;
}
