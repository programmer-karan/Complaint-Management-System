import 'package:cms/core/theme/app_colors.dart';
import 'package:cms/features/dashboard/views/widgets/complaint_tile.dart';
import 'package:cms/features/dashboard/viewmodels/dashboard_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/notifications/viewmodels/notifications_viewmodel.dart' as cms;

class ComplaintsListScreen extends ConsumerStatefulWidget {
  final String? initialFilter;

  const ComplaintsListScreen({super.key, this.initialFilter});

  @override
  ConsumerState<ComplaintsListScreen> createState() => _ComplaintsListScreenState();
}

class _ComplaintsListScreenState extends ConsumerState<ComplaintsListScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2, 
      vsync: this, 
      initialIndex: widget.initialFilter == 'resolved' ? 1 : 0
    );
    
    // Refresh the complaints when entering this screen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dashboardViewmodelProvider.notifier).loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardViewmodelProvider);
    final user = ref.watch(authViewModelProvider).user;
    final role = user?.role ?? '';
    final isStudent = role == 'student' || role == 'user' || role == '';

    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('Complaints', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        bottom: TabBar(
          controller: _tabController,
          labelColor: cs.primary,
          unselectedLabelColor: cs.onSurfaceVariant,
          indicatorColor: cs.primary,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Resolved'),
          ],
        ),
      ),
      body: state.isLoading 
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
              ? Center(child: Text(state.error!, style: const TextStyle(color: AppColors.error)))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildList(state.complaints.where((c) => c['status'] != 'resolved').toList()),
                    _buildList(state.complaints.where((c) => c['status'] == 'resolved').toList()),
                  ],
                ),
      floatingActionButton: isStudent ? FloatingActionButton(
        onPressed: () => context.push('/complaint/new'),
        backgroundColor: cs.primary,
        child: Icon(Icons.add, color: cs.onPrimary),
      ) : null,
      bottomNavigationBar: _ComplaintsBottomNav(),
    );
  }

  Widget _buildList(List<Map<String, dynamic>> items) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: AppColors.outlineVariant),
            const SizedBox(height: 16),
            Text(
              'No complaints found',
              style: TextStyle(fontSize: 16, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final e = items[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ComplaintListCard(
            icon: Icons.assignment_outlined,
            title: e['title'] ?? 'Unknown',
            category: e['category'] ?? 'General',
            dateLabel: e['created_at'] != null ? e['created_at'].toString().substring(0, 10) : 'Today',
            status: e['status'] == 'resolved' 
                  ? ComplaintStatus.resolved 
                  : (e['status'] == 'in_progress' ? ComplaintStatus.inProgress : ComplaintStatus.pending),
            onTap: () => context.push('/complaints/${e['id']}'),
          ),
        );
      },
    );
  }
}

// ── Bottom nav specifically for Complaints list screen ───────────────────────
class _ComplaintsBottomNav extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = AppColors.primary;
    final pillBg = AppColors.primaryContainer.withValues(alpha: 0.5);
    final user = ref.watch(authViewModelProvider).user;
    final role = user?.role ?? '';
    final notificationsState = ref.watch(cms.notificationsViewModelProvider);
    final unreadCount = notificationsState.items.where((n) => !n.isRead).length;

    final bool isAdminRole = role == 'admin' || role == 'sudo_admin';
    final bool isStaffRole = role == 'staff' || role == 'worker';

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.4), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: isAdminRole 
              ? [
                  _NavItem(icon: Icons.grid_view_rounded, label: 'Dashboard', onTap: () => context.go('/admin/dashboard')),
                  _NavItem(icon: Icons.assignment_outlined, label: 'Complaints', active: true, activeColor: primary, activeBg: pillBg),
                  _NavItem(icon: Icons.forum_outlined, label: 'Chat', onTap: () => context.push('/admin/chat')),
                  _NavItem(icon: Icons.people_outline, label: 'Staff', onTap: () => context.push('/admin/users')),
                  _NavItem(icon: Icons.settings_outlined, label: 'Settings', onTap: () => context.push('/settings')),
                ]
              : isStaffRole
                  ? [
                      _NavItem(icon: Icons.grid_view_rounded, label: 'Dashboard', onTap: () => context.go('/staff/dashboard')),
                      _NavItem(icon: Icons.assignment_outlined, label: 'Complaints', active: true, activeColor: primary, activeBg: pillBg),
                      _NavItem(icon: Icons.forum_outlined, label: 'Chat', onTap: () => context.push('/admin/chat')),
                      _NavItem(icon: Icons.notifications_outlined, label: 'Alerts', badgeCount: unreadCount, onTap: () => context.push('/notifications')),
                      _NavItem(icon: Icons.settings_outlined, label: 'Settings', onTap: () => context.push('/settings')),
                    ]
                  : [
                      _NavItem(icon: Icons.grid_view_rounded, label: 'Dashboard', onTap: () => context.go('/dashboard')),
                      _NavItem(icon: Icons.assignment_outlined, label: 'Complaints', active: true, activeColor: primary, activeBg: pillBg),
                      _NavItem(icon: Icons.forum_outlined, label: 'Chat', onTap: () => context.push('/chat')),
                      _NavItem(icon: Icons.notifications_outlined, label: 'Alerts', badgeCount: unreadCount, onTap: () => context.push('/notifications')),
                      _NavItem(icon: Icons.settings_outlined, label: 'Settings', onTap: () => context.push('/settings')),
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
