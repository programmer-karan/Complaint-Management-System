import 'package:cms/features/auth/repositories/auth_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cms/core/network/result.dart';
import 'package:cms/core/storage/token_manager.dart';
import 'package:cms/features/auth/models/auth_state.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.read(authApiProvider));
});

class AuthRepository {
  final AuthApi _api;

  AuthRepository(this._api);

  Future<bool> hasValidToken() async {
    return TokenManager.accessToken != null;
  }

  Future<Result<UserModel>> login({
    required String email,
    required String password,
  }) async {
    final result = await _api.login(email: email, password: password);

    switch (result) {
      case Success(:final data):
        final accessToken = data['access_token'] as String;
        final refreshToken = data['refresh_token'] as String;
        await TokenManager.setTokens(accessToken, refreshToken);

        final user = UserModel.fromJson(
          Map<String, dynamic>.from(data['user'] as Map),
        );
        return Success(user);

      case Failure(:final message, :final statusCode):
        return Failure(message, statusCode: statusCode);
    }
  }

  Future<Result<UserModel>> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String department,
  }) async {
    final result = await _api.register(
      name: name,
      email: email,
      password: password,
      phone: phone,
      department: department,
    );

    switch (result) {
      case Success(:final data):
        final accessToken = data['access_token'] as String;
        final refreshToken = data['refresh_token'] as String;
        await TokenManager.setTokens(accessToken, refreshToken);

        final user = UserModel.fromJson(
          Map<String, dynamic>.from(data['user'] as Map),
        );
        return Success(user);

      case Failure(:final message, :final statusCode):
        return Failure(message, statusCode: statusCode);
    }
  }

  Future<void> logout() async {
    // Best-effort call — ignore errors; always clear local tokens.
    await _api.logout();
    await TokenManager.clear();
  }
}
