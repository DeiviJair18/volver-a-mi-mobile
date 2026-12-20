import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/user.dart';

class GoogleSignInCancelledException implements Exception {
  const GoogleSignInCancelledException();
}

class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final UserModel user;
}

class AuthService {
  AuthService(this._apiClient);

  final ApiClient _apiClient;
  bool _googleInitialized = false;
  String? _remoteGoogleClientId;

  Future<bool> checkHealth() async {
    final response = await _apiClient.get('/health');
    final data = response.data;
    return data is Map<String, dynamic> && data['status'] == 'ok';
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required bool consentAccepted,
  }) async {
    final response = await _apiClient.post(
      '/auth/register',
      data: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
        'consent_accepted': consentAccepted,
      },
    );

    final data = response.data as Map<String, dynamic>;
    final token = (data['token'] ?? '').toString();
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

    if (token.isNotEmpty) {
      await _apiClient.tokenStorage.writeToken(token);
    }

    return AuthResult(token: token, user: user);
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      '/auth/login',
      data: {'email': email.trim(), 'password': password},
    );

    final data = response.data as Map<String, dynamic>;
    final token = (data['token'] ?? '').toString();
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

    if (token.isNotEmpty) {
      await _apiClient.tokenStorage.writeToken(token);
    }

    return AuthResult(token: token, user: user);
  }

  Future<String> _resolveGoogleServerClientId() async {
    final fromEnv = AppConstants.resolvedGoogleServerClientId;
    if (fromEnv.isNotEmpty) {
      return fromEnv;
    }

    if (_remoteGoogleClientId != null && _remoteGoogleClientId!.isNotEmpty) {
      return _remoteGoogleClientId!;
    }

    try {
      final response = await _apiClient.get('/auth/config');
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final fetched = (data['google_client_id'] ?? '').toString().trim();
        if (fetched.isNotEmpty) {
          _remoteGoogleClientId = fetched;
          return fetched;
        }
      }
    } catch (_) {
      // Fall through to friendly message if backend is unreachable.
    }

    return '';
  }

  Future<AuthResult> loginWithGoogle({bool consentAccepted = true}) async {
    try {
      final serverClientId = await _resolveGoogleServerClientId();
      final clientId = AppConstants.googleClientId.trim().isNotEmpty
          ? AppConstants.googleClientId.trim()
          : serverClientId;
      final isAndroid =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

      if (isAndroid && serverClientId.isEmpty) {
        throw const ApiException(
          message:
              'No encontramos GOOGLE_CLIENT_ID en la app ni en el servidor. Reinicia php artisan serve o inicia sesión con tu correo.',
        );
      }

      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          clientId: isAndroid ? null : (clientId.isEmpty ? null : clientId),
          serverClientId: serverClientId.isEmpty ? null : serverClientId,
        );
        _googleInitialized = true;
      }

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const ApiException(
          message:
              'Continuar con Google no está disponible en esta plataforma todavía. Usa tu correo y contraseña para ingresar.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          message:
              'Google no devolvió un token de identidad válido. Verifica GOOGLE_CLIENT_ID o inicia sesión con tu correo.',
        );
      }

      final response = await _apiClient.post(
        '/auth/google',
        data: {'id_token': idToken, 'consent_accepted': consentAccepted},
      );

      final data = response.data as Map<String, dynamic>;
      final token = (data['token'] ?? '').toString();
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);

      if (token.isNotEmpty) {
        await _apiClient.tokenStorage.writeToken(token);
      }

      return AuthResult(token: token, user: user);
    } on GoogleSignInCancelledException {
      rethrow;
    } on ApiException {
      rethrow;
    } on GoogleSignInException catch (error) {
      final desc = (error.description ?? '').toLowerCase();
      if (desc.contains('reauth') ||
          desc.contains('unregistered') ||
          desc.contains('[16]')) {
        throw const ApiException(
          message:
              'Google rechazó la firma de la app Android. Verifica el Package Name y el SHA-1 en Google Cloud Console.',
        );
      }
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        throw const GoogleSignInCancelledException();
      }
      if (error.code == GoogleSignInExceptionCode.clientConfigurationError ||
          error.code == GoogleSignInExceptionCode.providerConfigurationError) {
        throw const ApiException(
          message:
              'No se pudo validar la configuración de Google Sign-In en este dispositivo. Revisa GOOGLE_CLIENT_ID o usa tu correo.',
        );
      }
      throw const ApiException(
        message:
            'No pudimos completar el acceso con Google. Revisa tu conexión a internet o intenta con tu correo.',
      );
    } on UnsupportedError {
      throw const ApiException(
        message:
            'Continuar con Google no está disponible en este entorno. Usa tu correo y contraseña.',
      );
    } on PlatformException catch (error) {
      final code = error.code.toLowerCase();
      if (code.contains('cancel')) {
        throw const GoogleSignInCancelledException();
      }
      throw const ApiException(
        message:
            'Ocurrió un problema de configuración o conexión con Google Play Services. Intenta nuevamente o usa tu correo.',
      );
    } catch (_) {
      throw const ApiException(
        message:
            'No se pudo iniciar con Google en este dispositivo. Verifica tu conexión o usa tu correo y contraseña.',
      );
    }
  }

  Future<UserModel> me() async {
    final response = await _apiClient.get('/auth/me');
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<UserModel> uploadAvatar({
    required List<int> bytes,
    required String filename,
  }) async {
    final formData = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final response = await _apiClient.postMultipart(
      '/auth/avatar',
      formData: formData,
    );
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout() async {
    try {
      await _apiClient.post('/auth/logout');
    } finally {
      if (_googleInitialized) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {
          // Ignore Google sign-out errors during local logout cleanup.
        }
      }
      await _apiClient.tokenStorage.deleteToken();
    }
  }

  Future<void> deleteAccount() async {
    try {
      await _apiClient.delete('/auth/account');
    } finally {
      await _apiClient.tokenStorage.deleteToken();
    }
  }

  Future<String?> readStoredToken() => _apiClient.tokenStorage.readToken();
}
