import 'package:cms/core/theme/app_colors.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';
import 'package:cms/features/notifications/viewmodels/notifications_viewmodel.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:cms/features/admin/repositories/admin_api.dart';
import 'package:cms/core/network/result.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  final _searchCtrl = TextEditingController();

  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUsers();
    });
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final api = ref.read(adminApiProvider);
    final result = await api.getUsers();
    
    if (!mounted) return;
    
    if (result is Success<List<Map<String, dynamic>>>) {
      setState(() {
        _users = result.data;
        _isLoading = false;
      });
    } else if (result is Failure) {
      setState(() {
        _error = (result as Failure).message;
        _isLoading = false;
      });
    }
  }

  void _showAddUserDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final deptCtrl = TextEditingController();
    String role = 'Staff';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add New User'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email Address'),
              ),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
              TextField(
                controller: deptCtrl,
                decoration: const InputDecoration(labelText: 'Department'),
              ),
              DropdownButtonFormField<String>(
                initialValue: role,
                items: ['staff', 'student', 'admin', 'sudo_admin', 'worker']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e.toUpperCase())))
                    .toList(),
                onChanged: (v) => role = v ?? 'staff',
                decoration: const InputDecoration(labelText: 'Role'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final api = ref.read(adminApiProvider);
              final res = await api.createUser({
                'name': nameCtrl.text,
                'email': emailCtrl.text,
                'password': 'password123',
                'phone': phoneCtrl.text,
                'department': deptCtrl.text,
                'role': role,
              });

              if (!mounted) return;

              if (res is Success) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User added successfully')));
                _loadUsers();
              } else if (res is Failure) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((res as Failure).message)));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text('User Management', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // Search & Filter
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surface,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerHighest.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: const InputDecoration(
                        icon: Icon(Icons.search, size: 20),
                        hintText: 'Search users...',
                        border: InputBorder.none,
                      ),
                      onChanged: (v) => setState(() {}),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.filter_list),
                ),
              ],
            ),
          ),

          // User list
          Expanded(
            child: _isLoading 
                ? const Center(child: CircularProgressIndicator())
                : _error != null 
                    ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.error)))
                    : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _users.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final user = _users[index];
                final bool isActive = user['is_active'] == true;
                final statusStr = isActive ? 'Active' : 'Suspended';
                final nameStr = user['full_name'] ?? 'Unknown';

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.primaryContainer,
                            child: Text(
                              nameStr.length >= 2 ? nameStr.substring(0, 2).toUpperCase() : 'U',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.onPrimaryContainer),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      nameStr,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isActive ? AppColors.primaryContainer : AppColors.errorContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        statusStr,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: isActive ? AppColors.primary : AppColors.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${user['role']?.toString().toUpperCase()} • ${user['department'] ?? 'N/A'}',
                                  style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.email_outlined, size: 16, color: AppColors.outline),
                              const SizedBox(width: 6),
                              Text(user['email'], style: const TextStyle(fontSize: 12, color: AppColors.outline)),
                            ],
                          ),
                          Text(
                            '${user['active_complaints'] ?? 0} Reports',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              String selectedRole = user['role'] ?? 'staff';
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Update Role'),
                                  content: DropdownButtonFormField<String>(
                                    value: selectedRole,
                                    items: ['staff', 'student', 'admin', 'sudo_admin', 'worker']
                                        .map((e) => DropdownMenuItem(value: e, child: Text(e.toUpperCase())))
                                        .toList(),
                                    onChanged: (v) => selectedRole = v ?? selectedRole,
                                    decoration: const InputDecoration(labelText: 'Role'),
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                    FilledButton(
                                      onPressed: () async {
                                        final api = ref.read(adminApiProvider);
                                        final res = await api.updateUser(user['id'], {'role': selectedRole});
                                        if (!mounted) return;
                                        if (res is Success) {
                                          Navigator.pop(ctx);
                                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Role updated')));
                                          _loadUsers();
                                        } else {
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((res as Failure).message)));
                                        }
                                      },
                                      child: const Text('Update'),
                                    ),
                                  ],
                                ),
                              );
                            },
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit Role'),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final api = ref.read(adminApiProvider);
                              final res = await api.updateUser(user['id'], {'is_active': !isActive});
                              if (!mounted) return;
                              if (res is Success) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isActive ? 'User suspended' : 'User activated')));
                                _loadUsers();
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((res as Failure).message)));
                              }
                            },
                            icon: Icon(isActive ? Icons.block : Icons.check_circle_outline, size: 16, color: isActive ? AppColors.error : AppColors.primary),
                            label: Text(isActive ? 'Suspend' : 'Activate', style: TextStyle(color: isActive ? AppColors.error : AppColors.primary)),
                          ),
                        ],
                      )
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddUserDialog,
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
      bottomNavigationBar: const _BottomNav(),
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
