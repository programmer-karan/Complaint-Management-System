import 'package:cms/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class ComplaintCard extends StatelessWidget {
  final String title;
  final String status;
  const ComplaintCard({super.key, required this.title, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6,),
          Text(status),
        ],
      ),
    );
  }
}