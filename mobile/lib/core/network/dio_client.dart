import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api_config.dart';

class DioClient {
  DioClient({FlutterSecureStorage? storage, void Function()? onUnauthorized})
    : _storage = storage ?? const FlutterSecureStorage(),
      onUnauthorized = onUnauthorized {
    dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 20),
        headers: const {'Accept': 'application/json'},
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['Accept-Language'] = _languageCode;
          options.queryParameters['lang'] = _languageCode;
          final token = await _storage.read(key: _tokenKey);
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await clearToken();
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  static const String _tokenKey = 'educhain.jwt';
  final FlutterSecureStorage _storage;
  final void Function()? onUnauthorized;
  String _languageCode = 'es';
  late final Dio dio;

  void setLanguageCode(String code) {
    _languageCode = code;
  }

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);
}
