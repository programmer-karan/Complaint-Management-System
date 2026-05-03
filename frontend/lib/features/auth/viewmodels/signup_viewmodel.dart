import 'package:cms/features/auth/models/signup_state.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final signupViewModelProvider = NotifierProvider<SignupViewModel, SignupState>(
  SignupViewModel.new,
);

class SignupViewModel extends Notifier<SignupState> {
  @override
  SignupState build() => const SignupState();

  void togglePasswordVisibility() {
    state = state.copyWith(isPasswordObscured: !state.isPasswordObscured);
  }

  void toggleTerms(bool? value) {
    state = state.copyWith(agreedToTerms: value ?? false);
  }

  void setDepartment(String? department) {
    state = state.copyWith(selectedDepartment: department);
  }

  Future<void> submitSignup({
    required String name,
    required String email,
    required String password,
    required String number,
  }) async {
    if (!state.agreedToTerms) {
      state = state.copyWith(error: "You must agree to the Terms of Serive");
      return;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    await ref.read(authViewModelProvider.notifier).register(
          name: name,
          email: email,
          password: password,
          phone: number,
          department: state.selectedDepartment ?? 'Student',
        );

    final authState = ref.read(authViewModelProvider);
    if (authState.error != null) {
      state = state.copyWith(isLoading: false, error: authState.error);
    } else {
      state = state.copyWith(isLoading: false);
    }
  }
}
