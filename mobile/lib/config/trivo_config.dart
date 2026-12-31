/// Central build-time configuration for Trivo.
///
/// The user should never have to type a backend URL inside the app.
/// Set `TRIVO_API_URL` at build time (e.g. `--dart-define=TRIVO_API_URL=https://trivo-api.vercel.app`)
/// or update [defaultApiBaseUrl] once your Vercel backend is deployed.
class TrivoConfig {
  TrivoConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'TRIVO_API_URL',
    defaultValue: '',
  );

  static bool get hasBundledBackend => apiBaseUrl.trim().isNotEmpty;
}
