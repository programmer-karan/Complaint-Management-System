import 'package:cms/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cms/features/auth/viewmodels/auth_viewmodel.dart';

import 'package:cms/features/admin/repositories/admin_api.dart';
import 'package:cms/features/complaint/repositories/complaint_api.dart';
import 'package:cms/core/network/result.dart';
import 'package:cms/features/dashboard/viewmodels/dashboard_viewmodel.dart';

class ComplaintDetailScreen extends ConsumerStatefulWidget {
  final String complaintId;
  const ComplaintDetailScreen({super.key, required this.complaintId});

  @override
  ConsumerState<ComplaintDetailScreen> createState() => _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends ConsumerState<ComplaintDetailScreen> {
  Map<String, dynamic>? _complaint;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadComplaint();
    });
  }

  Future<void> _loadComplaint() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    
    final api = ref.read(complaintApiProvider);
    final res = await api.getComplaint(widget.complaintId);
    
    if (!mounted) return;

    if (res is Success<Map<String, dynamic>>) {
      setState(() {
        _complaint = res.data;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = (res as Failure).message;
        _isLoading = false;
      });
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved': return Colors.green;
      case 'in_progress': return Colors.blue;
      case 'rejected': return Colors.red;
      default: return Colors.orange;
    }
  }

  Future<void> _updateStatus(String status) async {
    final api = ref.read(complaintApiProvider);
    final res = await api.updateComplaint(widget.complaintId, {'status': status});
    if (!mounted) return;
    if (res is Success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Status updated to ${status.replaceAll('_', ' ')}')));
      _loadComplaint();
      ref.read(dashboardViewmodelProvider.notifier).loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((res as Failure).message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authViewModelProvider).user;
    final role = user?.role ?? '';
    final isAdminOrStaff = ['admin', 'staff', 'sudo_admin', 'worker'].contains(role);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(backgroundColor: AppColors.surface, title: const Text('Complaint Manager')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _complaint == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(backgroundColor: AppColors.surface, title: const Text('Complaint Manager')),
        body: Center(child: Text(_error ?? 'Complaint not found', style: const TextStyle(color: AppColors.error))),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App bar
            SliverAppBar(
              pinned: true,
              backgroundColor: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: const Icon(Icons.menu, color: AppColors.primary),
                onPressed: () {},
              ),
              title: Text(
                'Complaint Manager',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.surfaceContainerHighest,
                    child: Icon(Icons.person, size: 18, color: AppColors.onSurfaceVariant),
                  ),
                ),
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Breadcrumb
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            final role = user?.role ?? '';
                            if (role == 'admin' || role == 'sudo_admin') {
                              context.go('/admin/dashboard');
                            } else if (role == 'staff' || role == 'worker') {
                              context.go('/staff/dashboard');
                            } else {
                              context.go('/dashboard');
                            }
                          },
                          child: Text('← All Complaints', style: TextStyle(color: AppColors.primary, fontSize: 13)),
                        ),
                        Expanded(
                          child: Text(
                            '  /  #C-${widget.complaintId.substring(0, 8)}', 
                            style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Title
                    Text(
                      _complaint!['title'] ?? 'Untitled',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Status & date row
                    Row(
                      children: [
                        _StatusChip(label: _complaint!['status']?.toString().toUpperCase() ?? 'PENDING', color: _getStatusColor(_complaint!['status'] ?? 'pending')),
                        const SizedBox(width: 12),
                        Icon(Icons.calendar_today, size: 14, color: AppColors.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text('Reported ${_complaint!['created_at']?.toString().substring(0, 10) ?? 'Unknown'}', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Location
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 16, color: AppColors.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(_complaint!['location'] ?? 'Campus Site', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (isAdminOrStaff) ...[
                      // Action buttons
                      Row(
                        children: [
                          if (role == 'admin' || role == 'sudo_admin') ...[
                            FilledButton.icon(
                              onPressed: () => _showAssignBottomSheet(context),
                              icon: const Icon(Icons.person_add_outlined, size: 18),
                              label: const Text('Assign'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                shape: const StadiumBorder(),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          
                          if (_complaint!['status'] == 'pending')
                            OutlinedButton.icon(
                              onPressed: () => _updateStatus('in_progress'),
                              icon: const Icon(Icons.play_arrow_outlined, size: 18),
                              label: const Text('Start Working'),
                              style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                            ),
                            
                          if (_complaint!['status'] == 'in_progress')
                            OutlinedButton.icon(
                              onPressed: () => _updateStatus('resolved'),
                              icon: const Icon(Icons.check_circle_outline, size: 18),
                              label: const Text('Resolve'),
                              style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                            ),

                          if (role == 'admin' || role == 'sudo_admin' && _complaint!['status'] != 'resolved') ...[
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => _updateStatus('rejected'),
                              icon: const Icon(Icons.block, size: 18),
                              label: const Text('Reject'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: BorderSide(color: AppColors.error),
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Description card
                    _SectionCard(
                      title: 'Description',
                      icon: Icons.subject,
                      child: Text(
                        _complaint!['description'] ?? 'No description provided.',
                        style: TextStyle(
                          color: AppColors.onSurface,
                          height: 1.6,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Attachments card
                    if ((_complaint!['attachments'] as List).isNotEmpty)
                      _SectionCard(
                        title: 'Attachments',
                        icon: Icons.attach_file,
                        trailing: Text('${(_complaint!['attachments'] as List).length} Files', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
                        child: Column(
                          children: [
                            ...(_complaint!['attachments'] as List).map((a) => Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: _FileAttachment(
                                name: a['filename'] ?? 'File',
                                size: a['content_type'] ?? 'Unknown type',
                                url: a['url'],
                              ),
                            )),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),

                    if (_complaint!['assignee_name'] != null) ...[
                      _SectionCard(
                        title: 'ASSIGNED TO',
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.secondaryContainer,
                              child: Text((_complaint!['assignee_name'] ?? 'S').substring(0, 1).toUpperCase(), style: const TextStyle(color: AppColors.onSecondaryContainer, fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_complaint!['assignee_name'] ?? 'Staff', style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('Department Representative', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Reporter details card
                    _SectionCard(
                      title: 'REPORTER DETAILS',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.primaryContainer,
                                child: Text((_complaint!['reporter_name'] ?? 'U').substring(0, 1).toUpperCase(), style: TextStyle(color: AppColors.onPrimaryContainer, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_complaint!['reporter_name'] ?? 'Unknown Reporter', style: TextStyle(fontWeight: FontWeight.w600)),
                                  Text(_complaint!['reporter_department'] ?? 'Department Unknown', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(Icons.email_outlined, size: 16, color: AppColors.onSurfaceVariant),
                              const SizedBox(width: 8),
                              Text(_complaint!['reporter_email'] ?? 'Not provided', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    _SectionCard(
                      title: 'STATUS HISTORY',
                      child: Column(
                        children: [
                          _TimelineItem(
                            color: _getStatusColor(_complaint!['status']),
                            title: 'Current Status: ${_complaint!['status']?.toString().toUpperCase()}',
                            time: 'Last updated ${_complaint!['updated_at']?.toString().substring(0, 10)}',
                            description: 'The complaint is currently ${_complaint!['status']?.replaceAll('_', ' ')}.',
                            isFirst: true,
                          ),
                          _TimelineItem(
                            color: AppColors.outlineVariant,
                            title: 'Complaint Submitted',
                            time: '${_complaint!['created_at']?.toString().substring(0, 10)}',
                            description: 'Created via Mobile App by ${_complaint!['reporter_name'] ?? 'Unknown'}.',
                            isLast: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/complaints/${widget.complaintId}/chat'),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.chat_bubble, color: Colors.white),
      ),
    );
  }
  void _showAssignBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          expand: false,
          builder: (context, scrollController) {
            return Consumer(
              builder: (context, ref, child) {
                final adminApi = ref.read(adminApiProvider);
                
                return FutureBuilder<Result<List<Map<String, dynamic>>>>(
                  future: adminApi.getUsers(role: 'staff'), // Or could be any role that can handle it
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    
                    if (snapshot.hasError || (snapshot.hasData && snapshot.data is Failure)) {
                      return const Center(child: Text('Failed to load staff'));
                    }
                    
                    final staff = (snapshot.data as Success<List<Map<String, dynamic>>>).data;

                    return Column(
                      children: [
                        const SizedBox(height: 12),
                        Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.outlineVariant, borderRadius: BorderRadius.circular(2))),
                        const SizedBox(height: 16),
                        const Text('Assign Complaint', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search staff by name or email...',
                              prefixIcon: const Icon(Icons.search),
                              filled: true,
                              fillColor: AppColors.surfaceContainerHighest.withValues(alpha: 0.5),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: ListView.separated(
                            controller: scrollController,
                            itemCount: staff.length,
                            separatorBuilder: (context, index) => const Divider(),
                            itemBuilder: (context, index) {
                              final person = staff[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.primaryContainer,
                                  child: Text((person['full_name'] ?? 'U').substring(0, 1).toUpperCase(), style: const TextStyle(color: AppColors.onPrimaryContainer)),
                                ),
                                title: Text(person['full_name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text('${person['role']} • ${person['email']}', style: const TextStyle(fontSize: 12)),
                                onTap: () async {
                                  Navigator.pop(ctx);
                                  
                                  final api = ref.read(complaintApiProvider);
                                  final res = await api.updateComplaint(widget.complaintId, {'assignee_id': person['id']});
                                  
                                  if (context.mounted) {
                                    if (res is Success) {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Assigned to ${person['full_name']}')));
                                      ref.read(dashboardViewmodelProvider.notifier).loadData();
                                      _loadComplaint(); // reload to get new assignee
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text((res as Failure).message)));
                                    }
                                  }
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  }
                );
              }
            );
          },
        );
      },
    );
  }
}

// ── Reusable widgets ─────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  const _SectionCard({required this.title, this.icon, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: AppColors.onSurfaceVariant),
                const SizedBox(width: 8),
              ],
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              if (trailing != null) ...[
                const Spacer(),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _FileAttachment extends StatelessWidget {
  final String name;
  final String size;
  final String url;
  const _FileAttachment({required this.name, required this.size, required this.url});

  @override
  Widget build(BuildContext context) {
    final isImage = size.toLowerCase().contains('image');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: isImage ? AppColors.primaryContainer : AppColors.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(isImage ? Icons.image : Icons.description, color: isImage ? AppColors.primary : const Color(0xFFBA1A1A), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(size, style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              // Open URL logic
            },
            icon: Icon(Icons.open_in_new, color: AppColors.onSurfaceVariant, size: 20),
          ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final Color color;
  final String title;
  final String time;
  final String description;
  final bool isFirst;
  final bool isLast;
  final bool hasNote;

  const _TimelineItem({
    required this.color,
    required this.title,
    required this.time,
    required this.description,
    this.isFirst = false,
    this.isLast = false,
    this.hasNote = false,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12, height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppColors.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      Text(time, style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (hasNote)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border(
                          left: BorderSide(color: AppColors.outlineVariant, width: 3),
                        ),
                      ),
                      child: Text(description, style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant, height: 1.4)),
                    )
                  else
                    Text(description, style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant, height: 1.4)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
