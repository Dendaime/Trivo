import 'package:google_sign_in/google_sign_in.dart';
import '../config/trivo_config.dart';

class NativeGoogleSignInResult {
  const NativeGoogleSignInResult({
    required this.success,
    this.idToken = '',
    this.email = '',
    this.name = '',
    this.photoUrl = '',
    this.errorMessage = '',
  });

  final bool success;
  final String idToken;
  final String email;
  final String name;
  final String photoUrl;
  final String errorMessage;
}

/// Thin wrapper around `google_sign_in` v7+ (`GoogleSignIn.instance`).
class GoogleAuthService {
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    final clientId = TrivoConfig.googleClientId.trim();
    await GoogleSignIn.instance.initialize(
      clientId: clientId.isNotEmpty ? clientId : null,
    );
    _initialized = true;
  }

  Future<NativeGoogleSignInResult> signIn() async {
    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken ?? '';
      if (idToken.isEmpty) {
        return const NativeGoogleSignInResult(
          success: false,
          errorMessage:
              'Google no devolvió un ID token válido. Revisá GOOGLE_CLIENT_ID.',
        );
      }
      return NativeGoogleSignInResult(
        success: true,
        idToken: idToken,
        email: account.email,
        name: account.displayName ?? account.email.split('@').first,
        photoUrl: account.photoUrl ?? '',
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return const NativeGoogleSignInResult(
          success: false,
          errorMessage: 'Inicio de sesión cancelado.',
        );
      }
      return NativeGoogleSignInResult(
        success: false,
        errorMessage: 'Error de Google Sign-In: ${e.description ?? e.code.name}',
      );
    } catch (e) {
      return NativeGoogleSignInResult(
        success: false,
        errorMessage: 'No se pudo iniciar sesión con Google: $e',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore sign-out errors if user was not signed in natively.
    }
  }
}
