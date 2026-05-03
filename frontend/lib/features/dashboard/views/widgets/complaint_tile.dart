import 'package:flutter/material.dart';

enum ComplaintStatus { inProgress, pending, resolved }

extension ComplaintStatusX on ComplaintStatus {
  String get label => switch (this) {
    ComplaintStatus.inProgress => 'In Progress',
    ComplaintStatus.pending => 'Pending',
    ComplaintStatus.resolved => 'Resolved',
  };

  Color get dotColor => switch (this) {
    ComplaintStatus.inProgress => const Color(0xFF00ACC1),
    ComplaintStatus.pending => const Color(0xFFFFB300),
    ComplaintStatus.resolved => const Color(0xFF69F0AE),
  };

  Color get bgColor => switch (this) {
    ComplaintStatus.inProgress => const Color(0xFFE0F7FA),
    ComplaintStatus.pending => const Color(0xFFFFF8E1),
    ComplaintStatus.resolved => const Color(0xFF1B5E20),
  };

  Color get textColor => switch (this) {
    ComplaintStatus.inProgress => const Color(0xFF00838F),
    ComplaintStatus.pending => const Color(0xFFF57F17),
    ComplaintStatus.resolved => Colors.white,
  };
}

class ComplaintListCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String category;
  final String dateLabel;
  final ComplaintStatus status;
  final VoidCallback? onTap;

  const ComplaintListCard({
    super.key,
    required this.icon,
    required this.title,
    required this.category,
    required this.dateLabel,
    required this.status,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
              width: 0.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header row ─────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _Avatar(icon: icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$category  •  $dateLabel',
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Divider ────────────────────────────────────────────────
              Divider(
                height: 0.5,
                thickness: 0.5,
                indent: 16,
                endIndent: 16,
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),

              // ── Status chip ────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: _StatusChip(status: status),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final IconData icon;
  const _Avatar({required this.icon});

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.07);
    final color = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.55);

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final ComplaintStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: status.bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: status.dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: status.textColor,
            ),
          ),
        ],
      ),
    );
  }
}
