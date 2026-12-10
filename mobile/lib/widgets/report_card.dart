import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/date_formats.dart';
import '../models/report.dart';
import 'status_badge.dart';

class ReportCard extends StatelessWidget {
  final Report report;
  final bool showReporter;
  final VoidCallback onTap;

  const ReportCard({
    super.key,
    required this.report,
    this.showReporter = false,
    required this.onTap,
  });

  IconData _facilityIcon() {
    final name = (report.facility?.name ?? '').toLowerCase();
    if (name.contains('ac')) return Icons.ac_unit_rounded;
    if (name.contains('tv')) return Icons.tv_rounded;
    if (name.contains('proyektor')) return Icons.videocam_outlined;
    if (name.contains('pc') || name.contains('komputer')) return Icons.computer_rounded;
    if (name.contains('kursi') || name.contains('meja')) return Icons.chair_outlined;
    if (name.contains('wifi')) return Icons.wifi_rounded;
    return Icons.build_outlined;
  }

  String _formatHm(int totalSeconds) {
    final abs = totalSeconds.abs();
    final h = abs ~/ 3600;
    final m = (abs % 3600) ~/ 60;
    return '${h}j ${m.toString().padLeft(2, '0')}m';
  }

  (String text, Color color) _slaInfo() {
    if (report.isSlaStopped) {
      return report.slaBreached
          ? ('SLA Terlewati', AppColors.danger)
          : ('Tepat Waktu', AppColors.success);
    }
    if (report.slaBreached || report.slaRemainingSeconds <= 0) {
      if (report.slaDeadline != null) {
        final overdueSec = DateTime.now().difference(report.slaDeadline!).inSeconds;
        if (overdueSec > 0) {
          return ('Lewat ${_formatHm(overdueSec)}', AppColors.danger);
        }
      }
      return ('Overdue', AppColors.danger);
    }
    final remaining = report.slaDeadline != null
        ? report.slaDeadline!.difference(DateTime.now()).inSeconds
        : report.slaRemainingSeconds;
    final clamped = remaining < 0 ? 0 : remaining;
    final color = clamped <= 6 * 3600 ? AppColors.warning : AppColors.success;
    return (_formatHm(clamped), color);
  }

  @override
  Widget build(BuildContext context) {
    final facilityName = report.facility?.name ?? 'Fasilitas';
    final roomInfo = report.facility?.roomSummary ?? '-';
    final (slaText, slaColor) = _slaInfo();
    final createdText = report.createdAt != null
        ? AppDateFormats.shortDateTime.format(report.createdAt!)
        : '-';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.cardDecoration(),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primarySoftBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_facilityIcon(), color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusBadge(status: report.status),
                        const Spacer(),
                        Text(
                          slaText,
                          style: AppTypography.caption.copyWith(
                            color: slaColor,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$facilityName — ${report.description}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.h3.copyWith(fontSize: 14.5),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            showReporter && report.user != null
                                ? '$roomInfo • ${report.user!.name}'
                                : '$roomInfo • $createdText',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
