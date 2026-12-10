import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class PriorityBadge extends StatelessWidget {
  final String priority;

  const PriorityBadge({super.key, required this.priority});

  static String labelOf(String priority) {
    return switch (priority) {
      'high' => 'High • SLA 24j',
      'low' => 'Low • SLA 72j',
      _ => 'Medium • SLA 48j',
    };
  }

  static (Color bg, Color fg) colorsOf(String priority) {
    return switch (priority) {
      'high' => (AppColors.reopenedBg, AppColors.reopenedFg),
      'low' => (AppColors.lowBg, AppColors.lowFg),
      _ => (AppColors.pendingBg, AppColors.pendingFg),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colorsOf(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        labelOf(priority),
        style: AppTypography.badge.copyWith(color: fg),
      ),
    );
  }
}
