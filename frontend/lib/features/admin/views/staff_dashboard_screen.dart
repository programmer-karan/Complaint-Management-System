import 'package:cms/core/theme/app_colors.dart';
import 'package:cms/features/admin/repositories/admin_api.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/complaint/repositories/complaint_api.dart';
import 'package:cms/core/network/result.dart';
import 'package:cms/features/dashboard/viewmodels/dashboard_viewmodel.dart';
import 'package:cms/features/notifications/viewmodels/notifications_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class StaffDashboardScreen extends ConsumerStatefulWidget {
  const StaffDashboardScreen({super.key});

  @override
  ConsumerState<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends ConsumerState<StaffDashboardScreen> {
  Map<String, dynamic>? _stats;
  List<Map<String, dynamic>> _complaints = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final adminApi = ref.read(adminApiProvider);
    final complaintApi = ref.read(complaintApiProvider);

    final statsRes = await adminApi.getStaffStats();
    final complaintsRes = await complaintApi.getComplaints();

    if (!mounted) return;

    if (statsRes is Success<Map<String, dynamic>> && complaintsRes is Success<List<Map<String, dynamic>>>) {
      setState(() {
        _stats = statsRes.data;
        _complaints = complaintsRes.data;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = 'Failed to load dashboard data';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authViewModelProvider).user;
    final name = user?.name ?? 'Staff';
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
        child: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _TopBar(name: name, cs: cs)),
                SliverToBoxAdapter(child: _OverviewCards(stats: _stats, cs: cs)),
                SliverToBoxAdapter(child: _SectionHeader(title: 'My Assignments', cs: cs)),
                _AssignmentsList(complaints: _complaints, cs: cs),
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
              ],
            ),
      ),
      bottomNavigationBar: const _BottomNav(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final ColorScheme cs;
  const _SectionHeader({required this.title, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String name;
  final ColorScheme cs;
  const _TopBar({required this.name, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Staff Portal',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: cs.primary,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                'Welcome back, ${name.split(' ').first}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          CircleAvatar(
            radius: 20,
            backgroundColor: cs.primaryContainer,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'S',
              style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewCards extends StatelessWidget {
  final Map<String, dynamic>? stats;
  final ColorScheme cs;
  const _OverviewCards({this.stats, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              title: 'Assigned',
              value: stats?['assigned_total']?.toString() ?? stats?['assigned_count']?.toString() ?? '0',
              icon: Icons.assignment_outlined,
              color: cs.primary,
              cs: cs,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              title: 'Resolved',
              value: stats?['resolved']?.toString() ?? stats?['resolved_count']?.toString() ?? '0',
              icon: Icons.check_circle_outline,
              color: Colors.green,
              cs: cs,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              title: 'Pending',
              value: stats?['pending_count']?.toString() ?? '0',
              icon: Icons.hourglass_empty,
              color: Colors.orange,
              cs: cs,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final ColorScheme cs;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignmentsList extends StatelessWidget {
  final List<Map<String, dynamic>> complaints;
  final ColorScheme cs;
  const _AssignmentsList({required this.complaints, required this.cs});

  @override
  Widget build(BuildContext context) {
    if (complaints.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: cs.outlineVariant),
              const SizedBox(height: 16),
              Text('No assigned complaints', style: TextStyle(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) => _ComplaintCard(complaint: complaints[i], cs: cs),
          childCount: complaints.length,
        ),
      ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  final Map<String, dynamic> complaint;
  final ColorScheme cs;
  const _ComplaintCard({required this.complaint, required this.cs});

  @override
  Widget build(BuildContext context) {
    final status = complaint['status'] ?? 'pending';
    final priority = complaint['priority'] ?? 'medium';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        onTap: () => context.push('/complaints/${complaint['id']}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Badge(label: status.toUpperCase(), color: _getStatusColor(status, cs), cs: cs),
                const SizedBox(width: 8),
                _Badge(label: priority.toUpperCase(), color: _getPriorityColor(priority, cs), cs: cs),
              ],
            ),
            const SizedBox(height: 12),
            Text(complaint['title'] ?? 'No Title', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status, ColorScheme cs) {
    switch (status) {
      case 'resolved': return Colors.green;
      case 'in_progress': return Colors.blue;
      default: return Colors.orange;
    }
  }

  Color _getPriorityColor(String p, ColorScheme cs) {
    switch (p) {
      case 'high': case 'urgent': return Colors.red;
      case 'medium': return Colors.orange;
      default: return Colors.blue;
    }
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  final ColorScheme cs;
  const _Badge({required this.label, required this.color, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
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
              active: true,
              activeColor: primary,
              activeBg: pillBg,
              onTap: null,
            ),
            _NavItem(
              icon: Icons.assignment_outlined,
              label: 'Complaints',
              onTap: () => context.push('/complaints'),
            ),
            _NavItem(
              icon: Icons.forum_outlined,
              label: 'Chat',
              onTap: () => context.push('/admin/chat'),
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
