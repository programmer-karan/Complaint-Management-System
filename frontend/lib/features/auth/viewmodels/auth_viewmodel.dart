import 'package:cms/core/network/result.dart';
import 'package:cms/features/auth/repositories/auth_repository.dart';
import 'package:cms/features/auth/models/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authViewModelProvider = NotifierProvider<AuthViewModel, AuthState>(
  AuthViewModel.new,
);

class AuthViewModel extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Kick off token check without blocking build.
    Future.microtask(_init);
    return AuthState.initial();
  }

  Future<void> _init() async {
    final ok = await ref.read(authRepositoryProvider).hasValidToken();
    state = state.copyWith(isLoggedIn: ok);
  }

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final result = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);

    switch (result) {
      case Success(:final data):
        state = state.copyWith(isLoggedIn: true, isLoading: false, user: data);
      case Failure(:final message):
        state = state.copyWith(isLoading: false, error: message);
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String department,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final result = await ref.read(authRepositoryProvider).register(
          name: name,
          email: email,
          password: password,
          phone: phone,
          department: department,
        );

    switch (result) {
      case Success(:final data):
        state = state.copyWith(isLoggedIn: true, isLoading: false, user: data);
      case Failure(:final message):
        state = state.copyWith(isLoading: false, error: message);
    }
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = AuthState.initial();
  }
}
