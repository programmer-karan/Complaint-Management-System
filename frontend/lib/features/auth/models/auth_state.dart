class AuthState {
  final bool isLoggedIn;
  final bool isLoading;
  final String? error;
  final UserModel? user;

  const AuthState({
    this.isLoggedIn = false,
    this.isLoading = false,
    this.error,
    this.user,
  });

  factory AuthState.initial() => const AuthState();

  AuthState copyWith({
    bool? isLoggedIn,
    bool? isLoading,
    String? error,
    bool clearError = false,
    UserModel? user,
  }) {
    return AuthState(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      user: user ?? this.user,
    );
  }
}

class UserModel {
  final String id;
  final String email;
  final String name;
  final String role;

  const UserModel({required this.id, required this.email, required this.name, required this.role});

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'] as String,
    email: json['email'] as String,
    name: json['name'] as String,
    role: json['role'] as String? ?? 'user',
  );
}
