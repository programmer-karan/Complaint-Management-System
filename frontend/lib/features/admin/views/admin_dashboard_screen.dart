import 'dart:math';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/admin/repositories/admin_api.dart';
import 'package:cms/core/network/result.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  Map<String, dynamic>? _analytics;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAnalytics());
  }

  Future<void> _loadAnalytics() async {
    setState(() { _isLoading = true; _error = null; });
    final api = ref.read(adminApiProvider);
    final res = await api.getAnalytics();
    if (!mounted) return;
    if (res is Success<Map<String, dynamic>>) {
      setState(() { _analytics = res.data; _isLoading = false; });
    } else {
      setState(() { _error = (res as Failure).message; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authViewModelProvider).user;
    final initials = user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'A';
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
              child: Icon(Icons.shield_outlined, color: cs.onPrimary, size: 18),
            ),
            const SizedBox(width: 10),
            Text('Admin', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: cs.onSurface)),
          ],
        ),
        actions: [
          GestureDetector(
            onTap: () => context.push('/settings'),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: cs.primaryContainer,
              child: Text(initials, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error ?? 'Unknown error', style: TextStyle(color: cs.error)),
                      const SizedBox(height: 12),
                      OutlinedButton(onPressed: _loadAnalytics, child: const Text('Retry')),
                    ],
                  ))
                : RefreshIndicator(
                    onRefresh: _loadAnalytics,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text('Analytics Overview',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('Institutional performance metrics and resolution trends.',
                            style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6), fontSize: 14)),
                        const SizedBox(height: 20),
                        _MetricCard(
                          icon: Icons.description_outlined,
                          title: 'Total Complaints',
                          value: '${_analytics?['total_complaints'] ?? 0}',
                          badge: 'All Time',
                        ),
                        const SizedBox(height: 12),
                        _MetricCard(
                          icon: Icons.autorenew,
                          title: 'In Progress',
                          value: '${_analytics?['active_complaints'] ?? 0}',
                          badge: 'Active',
                        ),
                        const SizedBox(height: 12),
                        _MetricCard(
                          icon: Icons.check_circle_outline,
                          title: 'Resolved',
                          value: '${_analytics?['resolved_complaints'] ?? 0}',
                          badge: 'Closed',
                        ),
                        const SizedBox(height: 12),
                        _MetricCard(
                          icon: Icons.pending_outlined,
                          title: 'Pending',
                          value: '${_analytics?['pending_complaints'] ?? 0}',
                          badge: 'Waiting',
                        ),
                        const SizedBox(height: 24),
                        _buildCategoryCard(context),
                        const SizedBox(height: 24),
                        _buildPriorityCard(context),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
      ),
      bottomNavigationBar: _AdminBottomNav(),
    );
  }

  Widget _buildCategoryCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final categories = (_analytics?['categories'] as Map<String, dynamic>?) ?? {};
    final total = categories.values.fold<int>(0, (sum, v) => sum + (v as int? ?? 0));
    final categoryColors = [cs.primaryContainer, cs.secondary, cs.tertiary, cs.surfaceContainerHighest];
    final entries = categories.entries.toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Complaints by Category', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: cs.onSurface)),
          const SizedBox(height: 24),
          Center(
            child: SizedBox(
              width: 180, height: 180,
              child: CustomPaint(
                painter: _DonutPainter(
                  fractions: entries.isEmpty ? [1.0] : entries.map((e) => total > 0 ? (e.value as int) / total : 0.0).toList(),
                  colors: entries.isEmpty
                      ? [cs.surfaceContainerHighest]
                      : List.generate(entries.length, (i) => categoryColors[i % categoryColors.length]),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$total', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: cs.onSurface)),
                      Text('Total', style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          ...entries.asMap().entries.map((entry) {
            final idx = entry.key;
            final cat = entry.value;
            final pct = total > 0 ? ((cat.value as int) / total * 100).round() : 0;
            return _legend(categoryColors[idx % categoryColors.length], cat.key, '$pct%');
          }),
          if (entries.isEmpty)
            Center(child: Text('No data yet', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5)))),
        ],
      ),
    );
  }

  Widget _legend(Color c, String label, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
        Text(val, style: TextStyle(fontWeight: FontWeight.w500, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
      ]),
    );
  }

  Widget _buildPriorityCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final priorityStats = (_analytics?['priority_stats'] as Map<String, dynamic>?) ?? {};

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Resolution by Priority', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: cs.onSurface)),
          const SizedBox(height: 20),
          ...priorityStats.entries.map((entry) {
            final label = '${entry.key[0].toUpperCase()}${entry.key.substring(1)} Priority';
            final data = entry.value as Map<String, dynamic>;
            final total = data['total'] as int? ?? 0;
            final resolved = data['resolved'] as int? ?? 0;
            final color = entry.key == 'high' ? cs.error : (entry.key == 'medium' ? cs.primary : cs.primaryContainer);
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _priorityBar(label, resolved, total, color),
            );
          }),
          if (priorityStats.isEmpty)
            Center(child: Text('No priority data yet', style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5)))),
        ],
      ),
    );
  }

  Widget _priorityBar(String label, int resolved, int total, Color color) {
    final cs = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: color)),
        Text('$resolved / $total Resolved', style: TextStyle(fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: total > 0 ? resolved / total : 0,
          backgroundColor: cs.surfaceContainerHighest,
          color: color,
          minHeight: 8,
        ),
      ),
    ]);
  }
}

// ── Admin Bottom Nav ──────────────────────────────────────────────────────────

class _AdminBottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final primary = cs.primary;
    final pillBg = cs.primaryContainer.withValues(alpha: 0.5);

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4), width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _NavItem(icon: Icons.grid_view_rounded, label: 'Dashboard', active: true, activeColor: primary, activeBg: pillBg),
            _NavItem(icon: Icons.assignment_outlined, label: 'Complaints', onTap: () => context.push('/complaints')),
            _NavItem(icon: Icons.forum_outlined, label: 'Chat', onTap: () => context.push('/admin/chat')),
            _NavItem(icon: Icons.people_outline, label: 'Staff', onTap: () => context.push('/admin/users')),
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

  const _NavItem({required this.icon, required this.label, this.active = false, this.activeColor, this.activeBg, this.onTap});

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
              width: 48, height: 28,
              decoration: BoxDecoration(
                color: active ? activeBg : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(icon, size: 18, color: color),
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

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String badge;
  const _MetricCard({required this.icon, required this.title, required this.value, required this.badge});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: cs.primary, size: 20),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(badge, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: cs.primary)),
          ),
        ]),
        const SizedBox(height: 12),
        Text(title, style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: cs.onSurface)),
      ]),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> fractions;
  final List<Color> colors;

  _DonutPainter({required this.fractions, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 28.0;
    final rect = Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);
    double startAngle = -pi / 2;
    for (int i = 0; i < fractions.length; i++) {
      final sweep = 2 * pi * fractions[i];
      if (sweep > 0.01) {
        canvas.drawArc(
          rect, startAngle, sweep - 0.01, false,
          Paint()..color = colors[i]..style = PaintingStyle.stroke..strokeWidth = strokeWidth..strokeCap = StrokeCap.butt,
        );
      } else if (fractions.length == 1) {
        canvas.drawArc(
          rect, startAngle, 2 * pi, false,
          Paint()..color = colors[i]..style = PaintingStyle.stroke..strokeWidth = strokeWidth..strokeCap = StrokeCap.butt,
        );
      }
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
