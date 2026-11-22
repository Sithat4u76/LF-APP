import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Override with --dart-define=API_BASE_URL=http://HOST:8000/api/v1.
/// Android emulator uses 10.0.2.2; Chrome uses the computer's localhost.
String get defaultApiBaseUrl {
  const override = String.fromEnvironment('API_BASE_URL');
  if (override.isNotEmpty) return override;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000/api/v1';
  }
  return 'http://127.0.0.1:8000/api/v1';
}

class ApiFailure implements Exception {
  const ApiFailure(this.kind);
  final String kind;
}

abstract class AuthApi {
  Future<Map<String, dynamic>> login(String email, String password);
  Future<Map<String, dynamic>> register(
    String name,
    String studentId,
    String email,
    String password,
  );
  Future<Map<String, dynamic>> me(String token);
  Future<void> logout(String token);
  Future<void> forgot(String email);
  Future<void> resend(String token);
}

class LaravelAuthApi implements AuthApi {
  LaravelAuthApi({Dio? dio})
    : dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: defaultApiBaseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: {'Accept': 'application/json'},
            ),
          );
  final Dio dio;
  Future<Map<String, dynamic>> _request(
    Future<Response<dynamic>> Function() action,
  ) async {
    try {
      final response = await action();
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw const ApiFailure('unauthorized');
      if (e.response?.statusCode == 422) throw const ApiFailure('invalid');
      if (e.response?.statusCode == 429) throw const ApiFailure('rateLimit');
      throw const ApiFailure('network');
    }
  }

  @override
  Future<Map<String, dynamic>> login(String email, String password) => _request(
    () => dio.post('/login', data: {'email': email, 'password': password}),
  );
  @override
  Future<Map<String, dynamic>> register(
    String name,
    String studentId,
    String email,
    String password,
  ) => _request(
    () => dio.post(
      '/register',
      data: {
        'name': name,
        'student_id': studentId,
        'email': email,
        'password': password,
        'password_confirmation': password,
      },
    ),
  );
  @override
  Future<Map<String, dynamic>> me(String token) => _request(
    () => dio.get(
      '/me',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    ),
  );
  @override
  Future<void> forgot(String email) async {
    await _request(() => dio.post('/forgot-password', data: {'email': email}));
  }

  @override
  Future<void> resend(String token) async {
    await _request(
      () => dio.post(
        '/email/verification-notification',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      ),
    );
  }

  @override
  Future<void> logout(String token) async {
    try {
      await dio.post(
        '/logout',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) throw const ApiFailure('network');
    }
  }
}

abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

class SecureTokenStore implements TokenStore {
  const SecureTokenStore();
  static const _storage = FlutterSecureStorage();
  static const _key = 'laravel_access_token';
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  @override
  Future<void> delete() => _storage.delete(key: _key);
}
