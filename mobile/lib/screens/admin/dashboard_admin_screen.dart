import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/app_tab_header.dart';
import '../../widgets/report_card.dart';
import 'admin_report_detail_screen.dart';

class DashboardAdminScreen extends StatelessWidget {
  final VoidCallback onViewAllReports;
  final ValueChanged<String> onFilterReportsByStatus;
  final VoidCallback onOpenSlaMonitoring;
  final VoidCallback onOpenFacilities;
  final VoidCallback? onOpenProfile;

  const DashboardAdminScreen({
    super.key,
    required this.onViewAllReports,
    required this.onFilterReportsByStatus,
    required this.onOpenSlaMonitoring,
    required this.onOpenFacilities,
    this.onOpenProfile,
  });

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi,';
    if (hour < 15) return 'Selamat siang,';
    if (hour < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<ReportProvider>();
    final stats = provider.dashboardStats;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTabHeader(
              title: 'FixKampus Admin',
              badgeLabel: 'ADMIN PRODI SI',
              initials: user?.initials ?? 'AD',
              avatarPath: user?.avatarPath,
              isLoading: provider.isLoadingDashboard || provider.isLoadingList,
              onProfileTap: onOpenProfile,
              actions: [
                IconButton(
                  tooltip: 'Kelola Fasilitas & QR',
                  onPressed: onOpenFacilities,
                  icon: Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
                ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => Future.wait([
                  provider.fetchDashboard(),
                  provider.fetchReports(),
                ]),
                child: Builder(
                  builder: (_) {
                    if (provider.isLoadingDashboard && stats == null) {
                      return const LoadingView();
                    }
                    if (provider.dashboardError != null && stats == null) {
                      return ErrorStateView(
                        message: provider.dashboardError!,
                        onRetry: () => provider.fetchDashboard(),
                      );
                    }

                    final s = stats;

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: AppTheme.cardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_greetingText(), style: AppTypography.caption),
                              const SizedBox(height: 2),
                              Text(
                                user?.name ?? 'Admin',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.h1,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Berikut ringkasan fasilitas hari ini.',
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.38,
                    children: [
                      _AdminKpiCard(
                        label: 'Laporan Masuk',
                        value: (s?.pending ?? 0).toString(),
                        subtext: '${s?.total ?? 0} total laporan',
                        subtextColor: AppColors.success,
                        icon: Icons.inbox_outlined,
                        iconBg: AppColors.primarySoftBg,
                        iconColor: AppColors.primary,
                        onTap: () => onFilterReportsByStatus('pending'),
                      ),
                      _AdminKpiCard(
                        label: 'Diverifikasi',
                        value: (s?.verified ?? 0).toString(),
                        subtext: '${s?.reopened ?? 0} reopened',
                        subtextColor: AppColors.success,
                        icon: Icons.verified_outlined,
                        iconBg: AppColors.primarySoftBg,
                        iconColor: AppColors.primary,
                        onTap: () => onFilterReportsByStatus('verified'),
                      ),
                      _AdminKpiCard(
                        label: 'Dikerjakan',
                        value: (s?.inProgress ?? 0).toString(),
                        subtext: '${s?.done ?? 0} menunggu konfirmasi',
                        subtextColor: AppColors.success,
                        icon: Icons.engineering_outlined,
                        iconBg: AppColors.primarySoftBg,
                        iconColor: AppColors.primary,
                        onTap: () => onFilterReportsByStatus('in_progress'),
                      ),
                      _AdminKpiCard(
                        label: 'Lewat SLA',
                        value: (s?.slaBreached ?? 0).toString(),
                        subtext: 'Perlu tindakan',
                        subtextColor: AppColors.danger,
                        valueColor: AppColors.danger,
                        borderColor: AppColors.danger.withAlpha(90),
                        cardColor: AppColors.isDark
                            ? AppColors.reopenedBg.withAlpha(110)
                            : const Color(0xFFFFFBFB),
                        icon: Icons.warning_amber_rounded,
                        iconBg: AppColors.reopenedBg,
                        iconColor: AppColors.danger,
                        onTap: onOpenSlaMonitoring,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: onViewAllReports,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.border),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Lihat Semua Laporan',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Tren laporan mingguan', style: AppTypography.h2),
                      Text(
                        '7 hari',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _WeeklyTrendCard(
                    reports: provider.reports,
                    totalCount: s?.total ?? provider.reports.length,
                    doneCount: (s?.done ?? 0) + (s?.confirmed ?? 0),
                    onTimeRate: s?.slaOnTimeRate ?? 100.0,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Laporan terbaru', style: AppTypography.h2),
                      TextButton(
                        onPressed: onViewAllReports,
                        child: const Text('Lihat semua'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (provider.recentReports.isEmpty)
                    const EmptyStateView(
                      icon: Icons.inbox_outlined,
                      title: 'Belum ada laporan masuk',
                      subtitle: 'Laporan mahasiswa akan muncul di sini.',
                    )
                  else
                    ...provider.recentReports.map(
                      (report) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ReportCard(
                          report: report,
                          showReporter: true,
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
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );
  }
}

class _AdminKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtext;
  final Color subtextColor;
  final Color? valueColor;
  final Color? borderColor;
  final Color? cardColor;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback? onTap;

  const _AdminKpiCard({
    required this.label,
    required this.value,
    required this.subtext,
    required this.subtextColor,
    this.valueColor,
    this.borderColor,
    this.cardColor,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.cardDecoration(
            color: cardColor,
            borderColor: borderColor,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: AppTypography.caption),
                        const SizedBox(height: 4),
                        Text(
                          value,
                          style: AppTypography.h1.copyWith(
                            fontSize: 26,
                            color: valueColor ?? AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 18),
                  ),
                ],
              ),
              Text(
                subtext,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: subtextColor,
                  fontWeight: FontWeight.w500,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyTrendCard extends StatelessWidget {
  final List<Report> reports;
  final int totalCount;
  final int doneCount;
  final double onTimeRate;

  const _WeeklyTrendCard({
    required this.reports,
    required this.totalCount,
    required this.doneCount,
    required this.onTimeRate,
  });

  @override
  Widget build(BuildContext context) {
    const dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final masukPerDay = List<int>.filled(7, 0);
    final selesaiPerDay = List<int>.filled(7, 0);

    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    for (final r in reports) {
      final created = r.createdAt;
      if (created != null && created.isAfter(cutoff)) {
        masukPerDay[created.weekday - 1]++;
        if (r.status == 'done' || r.status == 'confirmed') {
          selesaiPerDay[created.weekday - 1]++;
        }
      }
    }

    int maxVal = 1;
    for (int i = 0; i < 7; i++) {
      maxVal = math.max(maxVal, math.max(masukPerDay[i], selesaiPerDay[i]));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              _LegendDot(color: AppColors.primary),
              const SizedBox(width: 6),
              Text('Masuk $totalCount', style: AppTypography.caption),
              const SizedBox(width: 14),
              const _LegendDot(color: Color(0xFF93C5FD)),
              const SizedBox(width: 6),
              Text('Selesai $doneCount', style: AppTypography.caption),
              const Spacer(),
              Text(
                'SLA ${onTimeRate.toStringAsFixed(1)}%',
                style: AppTypography.badge.copyWith(color: AppColors.success),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 112,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (idx) {
                final mRatio = masukPerDay[idx] / maxVal;
                final sRatio = selesaiPerDay[idx] / maxVal;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              width: 8,
                              height: math.max(8, 82 * mRatio),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              width: 8,
                              height: math.max(6, 82 * sRatio),
                              decoration: BoxDecoration(
                                color: const Color(0xFF93C5FD),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(dayLabels[idx], style: AppTypography.caption.copyWith(fontSize: 11)),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;

  const _LegendDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
