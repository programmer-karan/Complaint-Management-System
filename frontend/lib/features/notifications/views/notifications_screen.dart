import 'package:cms/core/theme/app_colors.dart';
import 'package:cms/features/notifications/viewmodels/notifications_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsViewModelProvider);

    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notifications',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          'Stay updated on your complaints.',
                          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14),
                        ),
                      ],
                    ),
                    if (state.unreadCount > 0)
                      TextButton(
                        onPressed: () =>
                            ref.read(notificationsViewModelProvider.notifier).markAllRead(),
                        child: const Text('Mark all read'),
                      ),
                  ],
                ),
              ),
            ),

            if (state.isLoading && state.items.isEmpty)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.error != null && state.items.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off, size: 48, color: cs.outline),
                      const SizedBox(height: 12),
                      Text(state.error!, style: TextStyle(color: cs.onSurfaceVariant)),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            ref.read(notificationsViewModelProvider.notifier).load(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else if (state.items.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none, size: 64, color: cs.outline),
                      const SizedBox(height: 12),
                      Text('No notifications yet',
                          style: TextStyle(color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                sliver: SliverList.separated(
                  itemCount: state.items.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final notif = state.items[i];
                    return _NotificationCard(
                      notif: notif,
                      onTap: () {
                        if (!notif.isRead) {
                          ref
                              .read(notificationsViewModelProvider.notifier)
                              .markRead(notif.id);
                        }
                        
                        final role = ref.read(authViewModelProvider).user?.role ?? '';
                        if (notif.type == 'message') {
                          if (notif.complaintId != null) {
                            context.push('/complaints/${notif.complaintId}/chat');
                          } else {
                            if (role == 'admin' || role == 'staff') {
                              context.push('/admin/chat');
                            } else {
                              context.push('/chat');
                            }
                          }
                        } else if (notif.complaintId != null) {
                          context.push('/complaints/${notif.complaintId}');
                        }
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: const _BottomNav(),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final NotificationItem notif;
  final VoidCallback onTap;

  const _NotificationCard({required this.notif, required this.onTap});

  IconData get _icon {
    switch (notif.type) {
      case 'resolved':
        return Icons.check_circle;
      case 'status_update':
        return Icons.update;
      case 'message':
        return Icons.forum;
      case 'info_required':
        return Icons.warning_rounded;
      default:
        return Icons.notifications;
    }
  }

  Color _iconBg(ColorScheme cs) {
    switch (notif.type) {
      case 'resolved':
        return cs.secondaryContainer;
      case 'message':
        return cs.primaryContainer;
      case 'info_required':
        return cs.errorContainer;
      default:
        return cs.surfaceContainerHighest;
    }
  }

  Color _iconColor(ColorScheme cs) {
    switch (notif.type) {
      case 'resolved':
        return cs.onSecondaryContainer;
      case 'message':
        return cs.onPrimaryContainer;
      case 'info_required':
        return cs.onErrorContainer;
      default:
        return cs.onSurfaceVariant;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: notif.isRead ? cs.surfaceContainerLow : cs.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border(
              left: BorderSide(
                color: notif.isRead ? Colors.transparent : cs.primary,
                width: 4,
              ),
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: _iconBg(cs), shape: BoxShape.circle),
                child: Icon(_icon, size: 22, color: _iconColor(cs)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notif.title,
                            style: TextStyle(
                              fontWeight: notif.isRead ? FontWeight.w500 : FontWeight.w700,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          _formatTime(notif.createdAt),
                          style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif.message,
                      style: TextStyle(
                          fontSize: 13, color: cs.onSurfaceVariant, height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (!notif.isRead) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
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
              onTap: () {
                if (role == 'admin') {
                  context.push('/admin/chat');
                } else {
                  context.push('/chat');
                }
              },
            ),
            _NavItem(
              icon: Icons.notifications_outlined,
              label: 'Alerts',
              active: true,
              activeColor: primary,
              activeBg: pillBg,
              badgeCount: unreadCount,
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
