import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/settings/viewmodels/settings_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cms/features/notifications/viewmodels/notifications_viewmodel.dart' as cms;

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authViewModelProvider).user;
    final initials = user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'U';
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        title: Text('Settings', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: cs.onSurface)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: cs.primaryContainer,
                  child: Text(
                    initials,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'User Name',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: cs.onSurface),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? 'user@college.edu',
                        style: TextStyle(fontSize: 14, color: cs.onSurface.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Preferences Section
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text('PREFERENCES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: cs.outline)),
          ),
          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.notifications_outlined, 
                title: 'Notifications', 
                trailing: Switch(
                  value: ref.watch(settingsViewModelProvider).notificationsEnabled, 
                  onChanged: (v) {
                    ref.read(settingsViewModelProvider.notifier).toggleNotifications(v);
                  },
                ),
              ),
              const Divider(height: 1, indent: 48),
              _SettingsTile(
                icon: Icons.dark_mode_outlined, 
                title: 'Dark Mode', 
                trailing: Switch(
                  value: ref.watch(settingsViewModelProvider).themeMode == ThemeMode.dark, 
                  onChanged: (v) {
                    ref.read(settingsViewModelProvider.notifier).toggleTheme(v);
                  },
                ),
              ),
              const Divider(height: 1, indent: 48),
              _SettingsTile(icon: Icons.language, title: 'Language', trailing: Text('English', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6))), onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Language settings coming soon')));
              }),
            ],
          ),
          const SizedBox(height: 24),

          // Support Section
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text('SUPPORT', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: cs.outline)),
          ),
          _SettingsGroup(
            children: [
              _SettingsTile(icon: Icons.help_outline, title: 'Help Center', onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Help Center coming soon')));
              }),
              const Divider(height: 1, indent: 48),
              _SettingsTile(icon: Icons.privacy_tip_outlined, title: 'Privacy Policy', onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Privacy Policy coming soon')));
              }),
              const Divider(height: 1, indent: 48),
              _SettingsTile(icon: Icons.info_outline, title: 'About CMS App', trailing: Text('v1.0.0', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6)))),
            ],
          ),
          const SizedBox(height: 32),

          // Logout Button
          FilledButton.icon(
            onPressed: () {
              ref.read(authViewModelProvider.notifier).logout();
              context.go('/login');
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
            style: FilledButton.styleFrom(
              backgroundColor: cs.errorContainer,
              foregroundColor: cs.error,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
      bottomNavigationBar: _SettingsBottomNav(),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;
  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({required this.icon, required this.title, this.trailing, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: cs.onSurface.withValues(alpha: 0.6)),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w500, color: cs.onSurface)),
      trailing: trailing ?? Icon(Icons.chevron_right, color: cs.outline),
    );
  }
}

// ── Bottom nav specifically for Settings screen ──────────────────────────────
class _SettingsBottomNav extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final primary = cs.primary;
    final pillBg = cs.primaryContainer.withValues(alpha: 0.5);
    final user = ref.watch(authViewModelProvider).user;
    final role = user?.role ?? '';
    final bool isAdminRole = role == 'admin' || role == 'sudo_admin';
    final bool isStaffRole = role == 'staff' || role == 'worker';

    // For badge
    final notificationsState = ref.watch(cms.notificationsViewModelProvider);
    final unreadCount = notificationsState.items.where((n) => !n.isRead).length;


    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: isAdminRole
              ? [
                  _NavItem(icon: Icons.grid_view_rounded, label: 'Dashboard', onTap: () => context.go('/admin/dashboard')),
                  _NavItem(icon: Icons.assignment_outlined, label: 'Complaints', onTap: () => context.push('/complaints')),
                  _NavItem(icon: Icons.forum_outlined, label: 'Chat', onTap: () => context.push('/admin/chat')),
                  _NavItem(icon: Icons.people_outline, label: 'Staff', onTap: () => context.push('/admin/users')),
                  _NavItem(icon: Icons.settings_outlined, label: 'Settings', active: true, activeColor: primary, activeBg: pillBg),
                ]
              : isStaffRole
                  ? [
                      _NavItem(icon: Icons.grid_view_rounded, label: 'Dashboard', onTap: () => context.go('/staff/dashboard')),
                      _NavItem(icon: Icons.assignment_outlined, label: 'Complaints', onTap: () => context.push('/complaints')),
                      _NavItem(icon: Icons.forum_outlined, label: 'Chat', onTap: () => context.push('/admin/chat')),
                      _NavItem(icon: Icons.notifications_outlined, label: 'Alerts', badgeCount: unreadCount, onTap: () => context.push('/notifications')),
                      _NavItem(icon: Icons.settings_outlined, label: 'Settings', active: true, activeColor: primary, activeBg: pillBg),
                    ]
                  : [
                      _NavItem(icon: Icons.grid_view_rounded, label: 'Dashboard', onTap: () => context.go('/dashboard')),
                      _NavItem(icon: Icons.assignment_outlined, label: 'Complaints', onTap: () => context.push('/complaints')),
                      _NavItem(icon: Icons.forum_outlined, label: 'Chat', onTap: () => context.push('/chat')),
                      _NavItem(
                        icon: Icons.notifications_outlined, 
                        label: 'Alerts', 
                        badgeCount: unreadCount,
                        onTap: () => context.push('/notifications'),
                      ),
                      _NavItem(icon: Icons.settings_outlined, label: 'Settings', active: true, activeColor: primary, activeBg: pillBg),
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
    final color = active
        ? (activeColor ?? cs.primary)
        : cs.onSurface.withValues(alpha: 0.45);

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
              decoration: BoxDecoration(
                color: active ? activeBg : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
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
