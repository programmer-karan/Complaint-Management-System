import 'package:cms/core/theme/app_colors.dart';
import 'package:cms/features/chat/viewmodels/chat_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/notifications/viewmodels/notifications_viewmodel.dart';

/// Admin sees a list of all user conversations.
class AdminConversationsScreen extends ConsumerWidget {
  const AdminConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(conversationsViewModelProvider);

    final cs = Theme.of(context).colorScheme;
    
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(conversationsViewModelProvider.notifier).load(),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.conversations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.forum_outlined, size: 64, color: cs.outline),
                      const SizedBox(height: 12),
                      Text('No conversations yet',
                          style: TextStyle(color: cs.onSurfaceVariant)),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: state.conversations.length,
                  separatorBuilder: (context, index) =>
                      Divider(height: 1, indent: 72, color: cs.outlineVariant.withValues(alpha: 0.4)),
                  itemBuilder: (context, i) {
                    final conv = state.conversations[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        radius: 24,
                        backgroundColor: cs.primaryContainer,
                        child: Text(
                          conv.userName.isNotEmpty ? conv.userName[0].toUpperCase() : 'U',
                          style: TextStyle(
                              color: cs.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 18),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(conv.userName,
                                style: TextStyle(
                                    fontWeight: conv.unreadCount > 0
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontSize: 15)),
                          ),
                          Text(
                            _formatTime(conv.lastMessageAt),
                            style: TextStyle(
                                fontSize: 11,
                                color: conv.unreadCount > 0
                                    ? cs.primary
                                    : cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                      subtitle: Row(
                        children: [
                          Expanded(
                            child: Text(
                              conv.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13,
                                  color: cs.onSurfaceVariant,
                                  fontWeight: conv.unreadCount > 0
                                      ? FontWeight.w600
                                      : FontWeight.normal),
                            ),
                          ),
                          if (conv.unreadCount > 0)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                  color: cs.primary,
                                  borderRadius: BorderRadius.circular(12)),
                              child: Text(
                                '${conv.unreadCount}',
                                style: TextStyle(
                                    color: cs.onPrimary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                        ],
                      ),
                      onTap: () => context.push('/chat/${conv.userId}', extra: conv.userName),
                    );
                  },
                ),
      bottomNavigationBar: const _BottomNav(),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inHours < 24) return DateFormat('HH:mm').format(dt);
    if (diff.inDays < 7) return DateFormat('EEE').format(dt);
    return DateFormat('MMM d').format(dt);
  }
}

class _BottomNav extends ConsumerWidget {
  const _BottomNav();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authViewModelProvider).user;
    final role = user?.role ?? '';
    final cs = Theme.of(context).colorScheme;
    final primary = cs.primary;
    final pillBg = cs.primaryContainer.withValues(alpha: 0.5);
    
    final notificationsState = ref.watch(notificationsViewModelProvider);
    final unreadCount = notificationsState.items.where((n) => !n.isRead).length;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _NavItem(
              icon: Icons.grid_view_rounded,
              label: 'Dashboard',
              onTap: () {
                if (role == 'admin' || role == 'sudo_admin') {
                  context.go('/admin/dashboard');
                } else if (role == 'staff' || role == 'worker') {
                  context.go('/staff/dashboard');
                } else {
                  context.go('/dashboard');
                }
              },
            ),
            _NavItem(
              icon: Icons.assignment_outlined,
              label: 'Complaints',
              onTap: () => context.push('/complaints'),
            ),
            _NavItem(
              icon: Icons.forum_outlined,
              label: 'Chat',
              active: true,
              activeColor: primary,
              activeBg: pillBg,
              onTap: null, // Already here
            ),
            _NavItem(
              icon: Icons.notifications_outlined,
              label: 'Alerts',
              badgeCount: unreadCount,
              onTap: () => context.push('/notifications'),
            ),
            _NavItem(
              icon: Icons.settings_outlined,
              label: 'Settings',
              onTap: () => context.push('/settings'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color? activeColor;
  final Color? activeBg;
  final VoidCallback? onTap;
  final int? badgeCount;

  const _NavItem({
    required this.icon,
    required this.label,
    this.active = false,
    this.activeColor,
    this.activeBg,
    this.onTap,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = active ? (activeColor ?? cs.primary) : cs.onSurface.withValues(alpha: 0.45);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 48,
              height: 28,
              decoration: BoxDecoration(color: active ? activeBg : Colors.transparent, borderRadius: BorderRadius.circular(999)),
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 18, color: color),
                  if (badgeCount != null && badgeCount! > 0)
                    Positioned(
                      top: -2,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: cs.error, shape: BoxShape.circle),
                        child: Text(
                          badgeCount! > 9 ? '9+' : badgeCount.toString(),
                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, color: color)),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}


