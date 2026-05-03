import 'package:cms/core/theme/app_colors.dart';
import 'package:cms/core/theme/app_strings.dart';
import 'package:cms/core/theme/app_text_styles.dart';
import 'package:cms/core/widgets/app_text_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../viewmodels/signup_viewmodel.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../models/auth_state.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signupViewModelProvider);
    final viewModel = ref.read(signupViewModelProvider.notifier);

    ref.listen<AuthState>(authViewModelProvider, (prev, next) {
      if (next.isLoggedIn && (prev == null || !prev.isLoggedIn)) {
        final role = next.user?.role ?? '';
        if (role == 'admin' || role == 'sudo_admin') {
          context.go('/admin/dashboard');
        } else if (role == 'staff' || role == 'worker') {
          context.go('/staff/dashboard');
        } else {
          context.go('/dashboard');
        }
      }
    });

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                _buildHeader(),
                SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.only(
                    top: 10.0,
                    bottom: 10.0,
                    left: 24.0,
                    right: 24.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.09),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          label: 'Full Name',
                          hint: 'Alok Pati',
                          icon: Icons.person_outline,
                          controller: _nameCtrl,
                          validator: (v) => v!.isEmpty ? 'Enter name' : null,
                        ),

                        AppTextField(
                          label: 'Phone Number',
                          hint: "Enter your number",
                          icon: Icons.phone,
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                        ),

                        AppTextField(
                          label: 'Email',
                          hint: 'alok@example.com',
                          icon: Icons.mail_outline,
                          controller: _emailCtrl,
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Enter email';
                            if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email';
                            return null;
                          },
                        ),


                        DropdownButtonFormField<String>(
                          initialValue: 'Computer Science',

                          items:
                              ['Computer Science', 'Mechanical Eng', 'Civil Eng', 'Electronics', 'Administration']
                                  .map(
                                    (dept) => DropdownMenuItem(
                                      value: dept,

                                      child: Text(dept),
                                    ),
                                  )
                                  .toList(),

                          onChanged: viewModel.setDepartment,

                          decoration: InputDecoration(
                            labelText: 'Department',

                            hintText: 'Select your department',

                            floatingLabelBehavior: FloatingLabelBehavior.auto,

                            prefixIcon: Icon(
                              Icons.business_outlined,

                              size: 20,
                              color: Colors.grey.shade600,
                            ),

                            filled: true,

                            fillColor: Theme.of(context).colorScheme.surface,

                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 18,

                              horizontal: 16,
                            ),

                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),

                              borderSide: BorderSide.none,
                            ),

                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),

                              borderSide: BorderSide.none,
                            ),

                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),

                              borderSide: const BorderSide(
                                color: Color(0xFF0A5C4A),

                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 8),

                        AppTextField(
                          label: 'Password',
                          hint: '********',
                          icon: Icons.lock_outline,
                          controller: _passCtrl,
                          obscureText: state.isPasswordObscured,
                          suffixIcon: IconButton(
                            onPressed: viewModel.togglePasswordVisibility,
                            icon: Icon(
                              state.isPasswordObscured
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Enter password';
                            if (v.length < 8) return 'Minimum 8 characters';
                            return null;
                          },
                        ),
                        Text(
                          'Must be at least 8 characters long.',
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 11),
                        ),
                        const SizedBox(height: 24),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: 24,
                              width: 24,
                              child: Checkbox(
                                value: state.agreedToTerms,
                                onChanged: viewModel.toggleTerms,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                activeColor: AppColors.onPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurface,
                                    fontSize: 13,
                                  ),
                                  children: [
                                    const TextSpan(text: 'I agree to the '),
                                    TextSpan(
                                      text: 'Terms of Service',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const TextSpan(text: ' and '),
                                    TextSpan(
                                      text: 'Privacy Policy',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const TextSpan(text: '.'),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        if (state.error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              state.error!,
                              style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          ),

                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.onPrimary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadiusGeometry.circular(30),
                            ),
                          ),
                          onPressed: state.isLoading
                              ? null
                              : () {
                                  if (_formKey.currentState!.validate()) {
                                    viewModel.submitSignup(
                                      name: _nameCtrl.text,
                                      email: _emailCtrl.text,
                                      password: _passCtrl.text,
                                      number: _phoneCtrl.text,
                                    );
                                  }
                                },
                          child: state.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Create Account',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                _buildFooter(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.person, color: Colors.white, size: 32),
        ),
        const SizedBox(height: 8),
        const Text(AppStrings.createAccount, style: AppTextStyles.headlineLg),
        const SizedBox(height: 8),
        const Text(
          AppStrings.joinUs,
          textAlign: TextAlign.center,
          style: AppTextStyles.labelSm,
        ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppStrings.haveAnAccount,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)),
          ),
          GestureDetector(
            onTap: () => context.go('/login'),
            child: Text(
              AppStrings.logIn,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
