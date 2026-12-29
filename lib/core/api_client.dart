import 'dart:ui' show PlatformDispatcher;

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'constants.dart';

abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    try {
      return await _storage.read(key: AppConstants.tokenStorageKey);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeToken(String token) async {
    await _storage.write(key: AppConstants.tokenStorageKey, value: token);
  }

  @override
  Future<void> deleteToken() async {
    try {
      await _storage.delete(key: AppConstants.tokenStorageKey);
    } catch (_) {
      // Ignore storage cleanup errors on unsupported environments.
    }
  }
}

class MemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async {
    _token = token;
  }

  @override
  Future<void> deleteToken() async {
    _token = null;
  }
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.validationErrors = const {},
    this.isNetworkError = false,
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> validationErrors;
  final bool isNetworkError;

  bool get isUnauthorized => statusCode == 401;
  bool get isValidation => statusCode == 422;

  String? firstErrorFor(String field) {
    final errors = validationErrors[field];
    if (errors == null || errors.isEmpty) {
      return null;
    }
    return errors.first;
  }

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    required this._tokenStorage,
    Dio? dio,
    this._onUnauthorized,
    String? countryCode,
  }) : _countryCode = resolveDeviceCountryCode(
         overrideCountryCode: countryCode,
       ),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: AppConstants.apiBaseUrl,
               connectTimeout: const Duration(seconds: 15),
               receiveTimeout: const Duration(seconds: 45),
               sendTimeout: const Duration(seconds: 15),
               headers: {
                 'Accept': 'application/json',
                 'Content-Type': 'application/json',
                 'X-Country-Code': resolveDeviceCountryCode(
                   overrideCountryCode: countryCode,
                 ),
               },
             ),
           ) {
    _dio.options.headers.putIfAbsent('X-Country-Code', () => _countryCode);
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers.putIfAbsent('X-Country-Code', () => _countryCode);
          final token = await _tokenStorage.readToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            final path = error.requestOptions.path;
            final isPublicAuth =
                path.endsWith('/auth/login') ||
                path.endsWith('/auth/register') ||
                path.endsWith('/auth/google');
            if (!isPublicAuth) {
              await _tokenStorage.deleteToken();
              _onUnauthorized?.call();
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  static const String _envCountryCode = String.fromEnvironment('COUNTRY_CODE');

  static String resolveDeviceCountryCode({String? overrideCountryCode}) {
    if (overrideCountryCode != null) {
      return overrideCountryCode.trim().toUpperCase();
    }
    if (_envCountryCode.trim().isNotEmpty) {
      return _envCountryCode.trim().toUpperCase();
    }
    try {
      final code =
          WidgetsBinding.instance.platformDispatcher.locale.countryCode ?? '';
      return code.trim().toUpperCase();
    } catch (_) {
      return (PlatformDispatcher.instance.locale.countryCode ?? '')
          .trim()
          .toUpperCase();
    }
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final String _countryCode;
  VoidCallback? _onUnauthorized;

  TokenStorage get tokenStorage => _tokenStorage;
  String get countryCode => _countryCode;
  Map<String, dynamic> get defaultHeaders =>
      Map<String, dynamic>.unmodifiable(_dio.options.headers);

  void setUnauthorizedHandler(VoidCallback? callback) {
    _onUnauthorized = callback;
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get<dynamic>(path, queryParameters: queryParameters);
    } catch (error) {
      throw parseError(error);
    }
  }

  Future<Response<dynamic>> post(String path, {Object? data}) async {
    try {
      return await _dio.post<dynamic>(path, data: data);
    } catch (error) {
      throw parseError(error);
    }
  }

  Future<Response<dynamic>> postMultipart(
    String path, {
    required FormData formData,
  }) async {
    try {
      return await _dio.post<dynamic>(
        path,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
    } catch (error) {
      throw parseError(error);
    }
  }

  Future<Response<dynamic>> put(String path, {Object? data}) async {
    try {
      return await _dio.put<dynamic>(path, data: data);
    } catch (error) {
      throw parseError(error);
    }
  }

  Future<Response<dynamic>> patch(String path, {Object? data}) async {
    try {
      return await _dio.patch<dynamic>(path, data: data);
    } catch (error) {
      throw parseError(error);
    }
  }

  Future<Response<dynamic>> delete(String path, {Object? data}) async {
    try {
      return await _dio.delete<dynamic>(path, data: data);
    } catch (error) {
      throw parseError(error);
    }
  }

  static ApiException parseError(Object error) {
    if (error is ApiException) {
      return error;
    }

    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      final data = error.response?.data;

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.connectionError) {
        return const ApiException(
          message:
              'No pudimos conectar con el servidor. Verifica que la API esté encendida y tu conexión activa.',
          isNetworkError: true,
        );
      }

      if (data is Map<String, dynamic>) {
        final validationErrors = <String, List<String>>{};
        final rawErrors = data['errors'];
        if (rawErrors is Map) {
          rawErrors.forEach((key, value) {
            if (value is List) {
              validationErrors[key.toString()] = value
                  .map((item) => item.toString())
                  .toList();
            } else if (value != null) {
              validationErrors[key.toString()] = [value.toString()];
            }
          });
        }

        String? extractedMessage;
        if (validationErrors.isNotEmpty) {
          extractedMessage = validationErrors.values.first.first;
        } else if (data['message'] is String &&
            (data['message'] as String).trim().isNotEmpty) {
          extractedMessage = (data['message'] as String).trim();
        }

        if (statusCode == 401) {
          return ApiException(
            message:
                extractedMessage ??
                'Tu sesión ha expirado o las credenciales no son válidas.',
            statusCode: 401,
            validationErrors: validationErrors,
          );
        }

        if (statusCode == 422) {
          return ApiException(
            message:
                extractedMessage ??
                'Revisa los datos ingresados e intenta nuevamente.',
            statusCode: 422,
            validationErrors: validationErrors,
          );
        }

        if (extractedMessage != null) {
          return ApiException(
            message: extractedMessage,
            statusCode: statusCode,
            validationErrors: validationErrors,
          );
        }
      }

      if (statusCode == 401) {
        return const ApiException(
          message: 'Tu sesión expiró. Inicia sesión nuevamente.',
          statusCode: 401,
        );
      }

      if (statusCode == 403) {
        return const ApiException(
          message: 'No tienes permiso para realizar esta acción.',
          statusCode: 403,
        );
      }

      if (statusCode == 404) {
        return const ApiException(
          message: 'No encontramos el recurso solicitado.',
          statusCode: 404,
        );
      }

      if (statusCode != null && statusCode >= 500) {
        return ApiException(
          message: 'Ocurrió un problema en el servidor. Intenta en unos momentos.',
          statusCode: statusCode,
        );
      }

      return ApiException(
        message: 'No pudimos completar la solicitud. Intenta nuevamente.',
        statusCode: statusCode,
      );
    }

    return const ApiException(
      message: 'Ocurrió un error inesperado. Intenta nuevamente.',
    );
  }
}
