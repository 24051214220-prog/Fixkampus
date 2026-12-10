import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  static String labelOf(String status) {
    return switch (status) {
      'pending' => 'Menunggu',
      'verified' => 'Diverifikasi',
      'in_progress' => 'Dikerjakan',
      'done' => 'Selesai',
      'confirmed' => 'Dikonfirmasi',
      'reopened' => 'Reopened',
      _ => status,
    };
  }

  static (Color bg, Color fg) colorsOf(String status) {
    return switch (status) {
      'pending' => (AppColors.pendingBg, AppColors.pendingFg),
      'verified' => (AppColors.verifiedBg, AppColors.verifiedFg),
      'in_progress' => (AppColors.inProgressBg, AppColors.inProgressFg),
      'done' => (AppColors.doneBg, AppColors.doneFg),
      'confirmed' => (AppColors.confirmedBg, AppColors.confirmedFg),
      'reopened' => (AppColors.reopenedBg, AppColors.reopenedFg),
      _ => (AppColors.border, AppColors.textSecondary),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colorsOf(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withAlpha(70), width: 0.8),
      ),
      child: Text(
        labelOf(status),
        style: AppTypography.badge.copyWith(color: fg),
      ),
    );
  }
}
