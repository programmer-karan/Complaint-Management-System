import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/auth/models/auth_state.dart';
import 'package:cms/features/auth/views/login_screen.dart';
import 'package:cms/features/complaint/views/complaint_screen.dart';
import 'package:cms/features/home/views/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Use a listenable so GoRouter re-evaluates redirect on auth change.
  final notifier = _AuthNotifierListenable(ref);

  return GoRouter(
    refreshListenable: notifier,
    initialLocation: '/home',
    redirect: (context, state) {
      final isLoggedIn = ref.read(authViewModelProvider).isLoggedIn;
      final onLogin = state.matchedLocation == '/login';
      if (!isLoggedIn && !onLogin) return '/login';
      if (isLoggedIn && onLogin) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: '/complaint/new',
        builder: (_, _) => const ComplaintScreen(),
      ),
    ],
  );
});

/// Bridges Riverpod state changes into a [Listenable] for GoRouter.
class _AuthNotifierListenable extends ChangeNotifier {
  _AuthNotifierListenable(Ref ref) {
    ref.listen<AuthState>(authViewModelProvider, (_, _) => notifyListeners());
  }
}
