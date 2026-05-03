import 'package:flutter/material.dart';

enum StatCardVariant { normal, accent }

class StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  /// Pass null to hide the count (e.g. the "New complaint" action card).
  final int? count;

  final StatCardVariant variant;
  final VoidCallback? onTap;

  const StatCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.count,
    this.variant = StatCardVariant.normal,
    this.onTap,
  });

  bool get _isAccent => variant == StatCardVariant.accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    final bg = _isAccent ? primary : theme.colorScheme.surface;
    final iconBg = _isAccent
        ? Colors.white.withValues(alpha: 0.15)
        : primary.withValues(alpha: 0.10);
    final iconColor = _isAccent ? Colors.white : primary;
    final titleColor = _isAccent ? Colors.white : theme.colorScheme.onSurface;
    final subtitleColor = _isAccent
        ? Colors.white.withValues(alpha: 0.75)
        : theme.colorScheme.onSurface.withValues(alpha: 0.55);
    final countColor = _isAccent ? Colors.white : theme.colorScheme.onSurface;
    final borderColor = _isAccent
        ? Colors.transparent
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.4);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _IconBadge(icon: icon, bg: iconBg, color: iconColor),
                  if (count != null)
                    Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w500,
                        color: countColor,
                        height: 1,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: titleColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 13, color: subtitleColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color color;

  const _IconBadge({required this.icon, required this.bg, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, size: 20, color: color),
    );
  }
}
