import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/auth/views/login_screen.dart';
import 'package:cms/features/auth/views/signup_screen.dart';
import 'package:cms/features/auth/views/forgot_password_screen.dart';
import 'package:cms/features/auth/views/check_email_screen.dart';
import 'package:cms/features/auth/views/reset_password_screen.dart';
import 'package:cms/features/complaint/views/complaint_screen.dart';
import 'package:cms/features/complaint/views/complaint_detail_screen.dart';
import 'package:cms/features/complaint/views/complaint_chat_screen.dart';
import 'package:cms/features/complaint/views/complaints_list_screen.dart';
import 'package:cms/features/dashboard/views/dashboard_screen.dart';
import 'package:cms/features/settings/views/settings_screen.dart';
import 'package:cms/features/notifications/views/notifications_screen.dart';
import 'package:cms/features/admin/views/admin_dashboard_screen.dart';
import 'package:cms/features/admin/views/staff_dashboard_screen.dart';
import 'package:cms/features/admin/views/user_management_screen.dart';
import 'package:cms/features/chat/views/user_chat_screen.dart';
import 'package:cms/features/chat/views/admin_conversations_screen.dart';
import 'package:cms/features/chat/views/direct_chat_screen.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter/foundation.dart';

class RouterNotifier extends ChangeNotifier {
  RouterNotifier(this._ref) {
    _ref.listen(
      authViewModelProvider,
      (previous, next) => notifyListeners(),
    );
  }

  final Ref _ref;
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authViewModelProvider);
      final isAuthRoute = state.uri.path == '/login' ||
          state.uri.path == '/signup' ||
          state.uri.path == '/forgot-password' ||
          state.uri.path == '/check-email' ||
          state.uri.path == '/reset-password';

      if (!authState.isLoggedIn && !isAuthRoute) return '/login';
      if (authState.isLoggedIn && isAuthRoute) {
        final role = authState.user?.role ?? '';
        if (role == 'admin' || role == 'sudo_admin') return '/admin/dashboard';
        if (role == 'staff' || role == 'worker') return '/staff/dashboard';
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/check-email',
        builder: (context, state) => CheckEmailScreen(email: state.extra as String?),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => ResetPasswordScreen(token: state.extra as String?),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/complaint/new',
        builder: (context, state) => const ComplaintScreen(),
      ),
      GoRoute(
        path: '/complaints/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ComplaintDetailScreen(complaintId: id);
        },
      ),
      GoRoute(
        path: '/complaints/:id/chat',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ComplaintChatScreen(complaintId: id);
        },
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/admin/dashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => const UserManagementScreen(),
      ),
      GoRoute(
        path: '/staff/dashboard',
        builder: (context, state) => const StaffDashboardScreen(),
      ),
      // Dummy route for "complaints" list (you can implement it similarly to dashboard recent list)
      GoRoute(
        path: '/complaints',
        builder: (context, state) {
          final filter = state.uri.queryParameters['filter'];
          return ComplaintsListScreen(initialFilter: filter);
        },
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) => const UserChatScreen(),
      ),
      GoRoute(
        path: '/chat/:userId',
        builder: (context, state) {
          final userId = state.pathParameters['userId']!;
          final name = state.extra as String? ?? 'Admin';
          return DirectChatScreen(otherUserId: userId, otherUserName: name);
        },
      ),
      GoRoute(
        path: '/admin/chat',
        builder: (context, state) => const AdminConversationsScreen(),
      ),
    ],
  );
});
