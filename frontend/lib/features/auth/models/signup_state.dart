class SignupState {
  final bool isLoading;
  final bool isPasswordObscured;
  final bool agreedToTerms;
  final String? selectedDepartment;
  final String? error;

  const SignupState({
    this.isLoading = false,
    this.isPasswordObscured = true,
    this.agreedToTerms = false,
    this.selectedDepartment,
    this.error,
  });

  SignupState copyWith({
    bool? isLoading,
    bool? isPasswordObscured,
    bool? agreedToTerms,
    String? selectedDepartment,
    String? error,
    bool clearError = false,
  }) {
    return SignupState(
      isLoading: isLoading ?? this.isLoading,
      isPasswordObscured: isPasswordObscured ?? this.isPasswordObscured,
      agreedToTerms: agreedToTerms ?? this.agreedToTerms,
      selectedDepartment: selectedDepartment ?? this.selectedDepartment,
      error: clearError ? null : error?? this.error,
    );
  }
}