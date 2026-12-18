import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/api_client.dart';
import '../core/constants.dart';
import '../models/user.dart';

class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final UserModel user;
}

class AuthService {
  AuthService(this._apiClient);

  final ApiClient _apiClient;
  bool _googleInitialized = false;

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

  Future<AuthResult> loginWithGoogle({bool consentAccepted = true}) async {
    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          clientId: AppConstants.googleClientId.isEmpty
              ? null
              : AppConstants.googleClientId,
          serverClientId: AppConstants.googleServerClientId.isEmpty
              ? null
              : AppConstants.googleServerClientId,
        );
        _googleInitialized = true;
      }

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const ApiException(
          message:
              'Continuar con Google no está configurado en esta plataforma todavía. Usa tu correo y contraseña para ingresar.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw const ApiException(
          message:
              'Google no devolvió un token de identidad. Verifica GOOGLE_CLIENT_ID o inicia sesión con tu correo.',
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
    } on ApiException {
      rethrow;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const ApiException(
          message: 'Cancelaste el inicio de sesión con Google.',
        );
      }
      throw const ApiException(
        message:
            'Google Sign-In aún no está configurado en este dispositivo. Puedes iniciar sesión con tu correo y contraseña.',
      );
    } on UnsupportedError {
      throw const ApiException(
        message:
            'Continuar con Google no está disponible en este entorno. Usa tu correo y contraseña.',
      );
    } on PlatformException {
      throw const ApiException(
        message:
            'Google Sign-In aún no cuenta con un Client ID configurado en este dispositivo. Usa tu correo y contraseña.',
      );
    } catch (_) {
      throw const ApiException(
        message:
            'No se pudo iniciar con Google en este dispositivo. Verifica la configuración o usa tu correo y contraseña.',
      );
    }
  }

  Future<UserModel> me() async {
    final response = await _apiClient.get('/auth/me');
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout() async {
    try {
      await _apiClient.post('/auth/logout');
    } finally {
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
