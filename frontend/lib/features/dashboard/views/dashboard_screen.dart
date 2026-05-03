import 'package:cms/features/dashboard/views/widgets/complaint_tile.dart';
import 'package:cms/features/dashboard/views/widgets/stat_card.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/dashboard/viewmodels/dashboard_viewmodel.dart';
import 'package:cms/features/notifications/viewmodels/notifications_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authViewModelProvider).user;
    final name = user?.name ?? 'User';
    final greeting = _greeting();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _TopBar(name: name)),
            SliverToBoxAdapter(
              child: _Greeting(greeting: greeting, name: name),
            ),
            SliverToBoxAdapter(child: _StatCards()),
            SliverToBoxAdapter(
              child: _SectionHeader(
                title: 'Recent submissions',
                onViewAll: () => context.push('/complaints'),
              ),
            ),
            SliverToBoxAdapter(child: _RecentList()),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
      bottomNavigationBar: const _BottomNav(),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

// ── Top bar ───────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final String name;
  const _TopBar({required this.name});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Dashboard',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          GestureDetector(
            onTap: () => context.push('/settings'),
            child: _AvatarButton(
              initials: name.isNotEmpty ? name[0].toUpperCase() : 'A',
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  final String initials;
  const _AvatarButton({required this.initials});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 18,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

// ── Greeting ──────────────────────────────────────────────────────────────────

class _Greeting extends StatelessWidget {
  final String greeting;
  final String name;
  const _Greeting({required this.greeting, required this.name});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting, $name',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Here is the status of your recent requests.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stat cards ────────────────────────────────────────────────────────────────

class _StatCards extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardViewmodelProvider);
    final activeCount = state.active;
    final resolvedCount = state.resolved;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          StatCard(
            icon: Icons.assignment_outlined,
            title: 'Active complaints',
            subtitle: 'Pending resolution',
            count: activeCount,
            onTap: () => context.push('/complaints?filter=active'),
          ),
          const SizedBox(height: 12),
          StatCard(
            icon: Icons.check_circle_outline,
            title: 'Resolved',
            subtitle: 'Past 30 days',
            count: resolvedCount,
            onTap: () => context.push('/complaints?filter=resolved'),
          ),
          const SizedBox(height: 12),
          StatCard(
            icon: Icons.add_circle_outline,
            title: 'New complaint',
            subtitle: 'Start a new request',
            variant: StatCardVariant.accent,
            onTap: () => context.push('/complaint/new'),
          ),
        ],
      ),
    );
  }
}

// ── Section header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onViewAll;
  const _SectionHeader({required this.title, this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          GestureDetector(
            onTap: onViewAll,
            child: Text(
              'View all',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Recent list ───────────────────────────────────────────────────────────────

class _RecentList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardViewmodelProvider);
    
    if (state.isLoading) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(24.0),
        child: CircularProgressIndicator(),
      ));
    }

    if (state.complaints.isEmpty) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Text('No complaints found.'),
      ));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: state.complaints
            .map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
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
              ),
            )
            .toList(),
      ),
    );
  }
}

// ── Bottom nav ────────────────────────────────────────────────────────────────

class _BottomNav extends ConsumerWidget {
  const _BottomNav();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Theme.of(context).colorScheme.primary;
    final pillBg = Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.5);
    final unread = ref.watch(unreadNotificationsCountProvider);

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4),
            width: 0.5,
          ),
        ),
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
            ),
            _NavItem(
              icon: Icons.assignment_outlined,
              label: 'Complaints',
              onTap: () => context.push('/complaints'),
            ),
            _NavItem(
              icon: Icons.forum_outlined,
              label: 'Chat',
              onTap: () => context.push('/chat'),
            ),
            _NavItem(
              icon: Icons.notifications_outlined,
              label: 'Alerts',
              badgeCount: unread,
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

