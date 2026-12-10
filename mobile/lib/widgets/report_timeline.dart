import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/date_formats.dart';
import '../models/report_log.dart';
import 'status_badge.dart';

class ReportTimeline extends StatelessWidget {
  final List<ReportLog> logs;

  const ReportTimeline({super.key, required this.logs});

  Color _dotColor(String status, bool isLatest) {
    if (!isLatest) return AppColors.border;
    if (status == 'reopened') return AppColors.danger;
    if (status == 'confirmed' || status == 'done') return AppColors.success;
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Belum ada riwayat perubahan status.', style: AppTypography.caption),
      );
    }

    return Column(
      children: List.generate(logs.length, (index) {
        final log = logs[index];
        final isLast = index == logs.length - 1;
        final dotColor = _dotColor(log.status, isLast);
        final actorName = log.changedBy?.name ?? 'Sistem';
        final timeStr =
            log.createdAt != null ? AppDateFormats.fullDateTime.format(log.createdAt!) : '-';

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isLast ? dotColor.withAlpha(70) : AppColors.textSecondary,
                          width: isLast ? 3 : 1,
                        ),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          color: AppColors.border,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusBadge(status: log.status),
                          const Spacer(),
                          Text(timeStr, style: AppTypography.caption),
                        ],
                      ),
                      if (log.note != null && log.note!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(log.note!, style: AppTypography.body),
                      ],
                      const SizedBox(height: 2),
                      Text(
                        'Oleh: $actorName',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
