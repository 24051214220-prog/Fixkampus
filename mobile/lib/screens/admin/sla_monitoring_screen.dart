import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/report.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/google_top_loading_bar.dart';
import '../../widgets/status_badge.dart';
import 'admin_report_detail_screen.dart';

class SlaMonitoringScreen extends StatefulWidget {
  final String initialFilter;

  const SlaMonitoringScreen({super.key, this.initialFilter = 'all'});

  @override
  State<SlaMonitoringScreen> createState() => _SlaMonitoringScreenState();
}

class _SlaMonitoringScreenState extends State<SlaMonitoringScreen> {
  late String _filter;
  bool _sortMostUrgent = true;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    _timerFallbackInit();
  }

  void _timerFallbackInit() {
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  bool _isOverdue(Report r, DateTime now) {
    if (r.isSlaStopped) return false;
    if (r.slaBreached) return true;
    if (r.slaDeadline == null) return false;
    return now.isAfter(r.slaDeadline!);
  }

  bool _isAlmostOut(Report r, DateTime now) {
    if (r.isSlaStopped || _isOverdue(r, now) || r.slaDeadline == null) return false;
    final remaining = r.slaDeadline!.difference(now);
    return remaining.inSeconds > 0 && remaining.inHours <= 6;
  }

  int _urgencySeconds(Report r, DateTime now) {
    if (r.slaDeadline == null) return 9999999;
    return r.slaDeadline!.difference(now).inSeconds;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final now = DateTime.now();
    final activeReports = <Report>[];
    final filtered = <Report>[];
    var overdueCount = 0;
    var almostOutCount = 0;

    for (final r in provider.reports) {
      if (!r.isActive) continue;
      activeReports.add(r);
      final overdue = _isOverdue(r, now);
      final almost = !overdue && _isAlmostOut(r, now);
      if (overdue) overdueCount++;
      if (almost) almostOutCount++;

      final matches = switch (_filter) {
        'overdue' => overdue,
        'almost' => almost,
        _ => true,
      };
      if (matches) filtered.add(r);
    }

    if (filtered.length > 1) {
      if (_sortMostUrgent) {
        filtered.sort((a, b) => _urgencySeconds(a, now).compareTo(_urgencySeconds(b, now)));
      } else {
        filtered.sort((a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          'Monitoring SLA',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          GoogleTopLoadingBar(isLoading: provider.isLoadingList),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => provider.fetchReports(),
              child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              decoration: AppTheme.cardDecoration(),
              child: Row(
                children: [
                  _SummaryMetricTap(
                    label: 'Laporan aktif',
                    value: activeReports.length,
                    color: AppColors.textPrimary,
                    selected: _filter == 'all',
                    onTap: () => setState(() => _filter = 'all'),
                  ),
                  Container(width: 1, height: 34, color: AppColors.border),
                  _SummaryMetricTap(
                    label: 'Hampir habis',
                    value: almostOutCount,
                    color: AppColors.warning,
                    selected: _filter == 'almost',
                    onTap: () => setState(() => _filter = _filter == 'almost' ? 'all' : 'almost'),
                  ),
                  Container(width: 1, height: 34, color: AppColors.border),
                  _SummaryMetricTap(
                    label: 'Lewat SLA',
                    value: overdueCount,
                    color: AppColors.danger,
                    selected: _filter == 'overdue',
                    onTap: () => setState(() => _filter = _filter == 'overdue' ? 'all' : 'overdue'),
                  ),
                ],
              ),
            ),
            if (overdueCount > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: AppTheme.cardDecoration(
                  color: AppColors.pendingBg,
                  borderColor: AppColors.warning.withAlpha(140),
                ),
                child: Row(
                  children: [
                    Icon(Icons.notifications_active_outlined,
                        color: AppColors.warning, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$overdueCount laporan perlu perhatian segera',
                            style: AppTypography.h3.copyWith(fontSize: 13.5),
                          ),
                          Text(
                            'Prioritaskan laporan yang telah melewati SLA.',
                            style: AppTypography.caption,
                          ),
                        ],
                      ),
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
                  _sortMostUrgent ? 'Urutan paling mendesak' : 'Urutan terbaru',
                  style: AppTypography.caption,
                ),
                InkWell(
                  onTap: () => setState(() => _sortMostUrgent = !_sortMostUrgent),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      children: [
                        Icon(Icons.swap_vert_rounded, size: 16, color: AppColors.primary),
                        SizedBox(width: 4),
                        Text(
                          'Urutkan',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (provider.isLoadingList && activeReports.isEmpty)
              const LoadingView()
            else if (filtered.isEmpty)
              const EmptyStateView(
                icon: Icons.verified_outlined,
                title: 'Tidak ada laporan SLA pada filter ini',
                subtitle: 'Ketuk metric di atas untuk melihat semua laporan aktif.',
              )
            else
              ...filtered.map(
                (report) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _SlaMonitorCard(
                    report: report,
                    isOverdue: _isOverdue(report, now),
                    isAlmostOut: _isAlmostOut(report, now),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AdminReportDetailScreen(reportId: report.id),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  ],
),
);
  }
}

class _SummaryMetricTap extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _SummaryMetricTap({
    required this.label,
    required this.value,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: selected
              ? BoxDecoration(
                  color: color.withAlpha(18),
                  borderRadius: BorderRadius.circular(10),
                )
              : null,
          child: Column(
            children: [
              Text('$value', style: AppTypography.h1.copyWith(color: color)),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlaMonitorCard extends StatelessWidget {
  final Report report;
  final bool isOverdue;
  final bool isAlmostOut;
  final VoidCallback onTap;

  const _SlaMonitorCard({
    required this.report,
    required this.isOverdue,
    required this.isAlmostOut,
    required this.onTap,
  });

  String _formatHm(Duration d) {
    final abs = d.abs();
    final h = abs.inHours;
    final m = (abs.inMinutes % 60).toString().padLeft(2, '0');
    return '${h}j ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = isOverdue
        ? AppColors.danger
        : isAlmostOut
            ? AppColors.warning
            : AppColors.success;

    final deadline = report.slaDeadline;
    final diff = deadline != null ? deadline.difference(DateTime.now()) : Duration.zero;
    final totalHours = switch (report.priority) {
      'high' => 24,
      'low' => 72,
      _ => 48,
    };
    final progress = isOverdue
        ? 1.0
        : (diff.inSeconds / (totalHours * 3600)).clamp(0.1, 1.0);

    final timerTitle = isOverdue ? 'Lewat batas' : 'Sisa SLA';
    final timerValue = isOverdue ? '+${_formatHm(diff)}' : _formatHm(diff);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: AppTheme.cardDecoration(),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4.5, color: accentColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (isOverdue)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.reopenedBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '• Overdue',
                                  style: AppTypography.badge.copyWith(color: AppColors.danger),
                                ),
                              )
                            else
                              StatusBadge(status: report.status),
                            const Spacer(),
                            Text(
                              '#FK-${report.id.toString().padLeft(4, '0')}',
                              style: AppTypography.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${report.facility?.name ?? 'Fasilitas'} — ${report.description}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.h3,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                report.facility?.roomSummary ?? '-',
                                style: AppTypography.caption,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 5,
                            backgroundColor: AppColors.border,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: accentColor.withAlpha(24),
                                shape: BoxShape.circle,
                                border: Border.all(color: accentColor.withAlpha(110), width: 1.5),
                              ),
                              child: Icon(
                                isOverdue
                                    ? Icons.warning_amber_rounded
                                    : Icons.timer_outlined,
                                color: accentColor,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(timerTitle, style: AppTypography.caption.copyWith(fontSize: 11)),
                                Text(
                                  timerValue,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: accentColor,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  report.technicianName ?? 'Belum ditugaskan',
                                  style: AppTypography.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'Petugas',
                                  style: AppTypography.caption.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
