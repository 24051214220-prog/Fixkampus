import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../core/app_theme.dart';
import '../core/date_formats.dart';
import '../models/report.dart';
import '../models/report_log.dart';
import '../screens/shared/activity_history_screen.dart';
import 'priority_badge.dart';
import 'report_timeline.dart';
import 'sla_countdown_banner.dart';
import 'status_badge.dart';

class ReportDetailContent extends StatelessWidget {
  final Report report;
  final bool showReporter;

  const ReportDetailContent({
    super.key,
    required this.report,
    this.showReporter = false,
  });

  String _reportCode() => '#FK-${report.id.toString().padLeft(4, '0')}';

  @override
  Widget build(BuildContext context) {
    final photoUrl = ApiConfig.storageUrl(report.photoPath);
    final createdText = report.createdAt != null
        ? AppDateFormats.fullDateTime.format(report.createdAt!)
        : '-';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SlaCountdownBanner(report: report),
        const SizedBox(height: 14),
        Row(
          children: [
            StatusBadge(status: report.status),
            const SizedBox(width: 8),
            PriorityBadge(priority: report.priority),
            const Spacer(),
            Text(
              _reportCode(),
              style: AppTypography.caption.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${report.facility?.name ?? 'Fasilitas'} — ${report.description}',
          style: AppTypography.h2,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.location_on_outlined, size: 15, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                '${report.facility?.roomSummary ?? '-'} • $createdText',
                style: AppTypography.caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _PhotoPreviewCard(photoUrl: photoUrl),
        if (report.reopenNote != null && report.reopenNote!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.cardDecoration(
              color: AppColors.reopenedBg,
              borderColor: AppColors.danger.withAlpha(90),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.report_problem_outlined, color: AppColors.danger, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Catatan Reopen / Penolakan',
                      style: AppTypography.h3.copyWith(color: AppColors.danger, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  report.reopenNote!,
                  style: AppTypography.body.copyWith(color: AppColors.reopenedFg),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              showReporter ? 'Progres pekerjaan' : 'Progres laporan',
              style: AppTypography.h3,
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ActivityHistoryScreen(initialReportId: report.id),
                  ),
                );
              },
              icon: const Icon(Icons.history_rounded, size: 16),
              label: const Text('Riwayat Aktivitas'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        _ProgressStepperCard(report: report),
        if ((showReporter && report.user != null) ||
            (report.technicianName != null && report.technicianName!.isNotEmpty)) ...[
          const SizedBox(height: 14),
          Text(
            showReporter ? 'Informasi Pelapor & Petugas' : 'Petugas yang menangani',
            style: AppTypography.h3,
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: AppTheme.cardDecoration(),
            child: Column(
              children: [
                if (showReporter && report.user != null)
                  _InfoRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Pelapor',
                    value: '${report.user!.name} (${report.user!.username})',
                  ),
                if (showReporter &&
                    report.user != null &&
                    report.technicianName != null &&
                    report.technicianName!.isNotEmpty)
                  const Divider(height: 20),
                if (report.technicianName != null && report.technicianName!.isNotEmpty)
                  _InfoRow(
                    icon: Icons.engineering_outlined,
                    label: 'Teknisi Bertugas',
                    value: report.technicianName!,
                  ),
              ],
            ),
          ),
        ],
        if (report.logs.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Log Aktivitas Detail', style: AppTypography.h3),
                const SizedBox(height: 12),
                ReportTimeline(logs: report.logs),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ProgressStepperCard extends StatelessWidget {
  final Report report;

  const _ProgressStepperCard({required this.report});

  int _currentStageIndex() {
    return switch (report.status) {
      'pending' => 1,
      'verified' => 2,
      'reopened' => 2,
      'in_progress' => 4,
      'done' => 4,
      'confirmed' => 6,
      _ => 1,
    };
  }

  ReportLog? _lastLogFor(String status) {
    for (final log in report.logs.reversed) {
      if (log.status == status) return log;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final stage = _currentStageIndex();

    String? timeFor(String status) {
      final log = _lastLogFor(status);
      if (log?.createdAt == null) return null;
      return AppDateFormats.timelineTime.format(log!.createdAt!);
    }

    final steps = [
      ('Laporan terkirim', timeFor('pending')),
      ('Diverifikasi admin', timeFor('verified')),
      ('Petugas ditugaskan', timeFor('in_progress')),
      ('Sedang dikerjakan', timeFor('in_progress')),
      (
        'Menunggu konfirmasi',
        timeFor('done') ?? (report.status == 'done' ? 'Menunggu tindakan pelapor' : null),
      ),
      ('Selesai', timeFor('confirmed')),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: List.generate(steps.length, (idx) {
          final isCompleted = idx < stage || (report.status == 'confirmed');
          final isCurrent = !isCompleted && idx == stage;
          final isLast = idx == steps.length - 1;
          final (title, subtitle) = steps[idx];

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? AppColors.success
                              : isCurrent
                                  ? AppColors.primary
                                  : AppColors.background,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCompleted
                                ? AppColors.success
                                : isCurrent
                                    ? AppColors.primary
                                    : AppColors.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: isCompleted
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 15)
                            : Text(
                                '${idx + 1}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isCurrent ? Colors.white : AppColors.textSecondary,
                                ),
                              ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 1.5,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: isCompleted ? AppColors.success.withAlpha(120) : AppColors.border,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.h3.copyWith(
                            fontSize: 14,
                            color: (isCompleted || isCurrent)
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle ?? '—',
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
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTypography.caption),
              const SizedBox(height: 2),
              Text(value, style: AppTypography.body.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _PhotoPreviewCard extends StatelessWidget {
  final String? photoUrl;

  const _PhotoPreviewCard({required this.photoUrl});

  @override
  Widget build(BuildContext context) {
    if (photoUrl == null) {
      return Container(
        height: 160,
        width: double.infinity,
        decoration: AppTheme.cardDecoration(color: AppColors.surface),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_not_supported_outlined, size: 40, color: AppColors.textSecondary),
            SizedBox(height: 8),
            Text('Tidak ada foto kerusakan', style: AppTypography.caption),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.black,
            insetPadding: const EdgeInsets.all(12),
            child: Stack(
              children: [
                InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Center(
                    child: Image.network(photoUrl!, fit: BoxFit.contain),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    style: IconButton.styleFrom(backgroundColor: Colors.black54),
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            Image.network(
              photoUrl!,
              height: 200,
              width: double.infinity,
              cacheWidth: 900,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 160,
                width: double.infinity,
                decoration: AppTheme.cardDecoration(),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.broken_image_outlined, size: 40, color: AppColors.textSecondary),
                    SizedBox(height: 8),
                    Text('Foto gagal dimuat', style: AppTypography.caption),
                  ],
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.zoom_in_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text('Tap untuk perbesar', style: TextStyle(color: Colors.white, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
