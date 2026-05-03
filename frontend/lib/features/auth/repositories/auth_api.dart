import 'package:cms/core/network/api_service.dart';
import 'package:cms/core/network/result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.read(apiServiceProvider));
});

class AuthApi {
  final ApiService _api;

  AuthApi(this._api);

  Future<Result<Map<String, dynamic>>> login({
    required String email,
    required String password,
  }) async {
    return _api.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
      parser: (data) => Map<String, dynamic>.from(data as Map),
    );
  }

  Future<Result<Map<String, dynamic>>> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String department,
  }) async {
    return _api.post<Map<String, dynamic>>(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
        'department': department,
      },
      parser: (data) => Map<String, dynamic>.from(data as Map),
    );
  }

  Future<Result<Map<String, dynamic>>> refreshToken(String refreshToken) async {
    return _api.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refresh_token': refreshToken},
      parser: (data) => Map<String, dynamic>.from(data as Map),
    );
  }

  Future<Result<void>> logout() async {
    return _api.post<void>('/auth/logout');
  }
}
