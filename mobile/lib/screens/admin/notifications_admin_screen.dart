import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/date_formats.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/app_tab_header.dart';
import 'admin_report_detail_screen.dart';

class NotificationsAdminScreen extends StatefulWidget {
  final VoidCallback? onOpenFacilities;
  final VoidCallback? onOpenProfile;

  const NotificationsAdminScreen({
    super.key,
    this.onOpenFacilities,
    this.onOpenProfile,
  });

  @override
  State<NotificationsAdminScreen> createState() => _NotificationsAdminScreenState();
}

class _NotificationsAdminScreenState extends State<NotificationsAdminScreen> {
  String _selectedCategory = 'all';

  (IconData icon, Color color, Color bg, String title, String body, bool highlight)
      _buildNotifMeta(Report r) {
    final fac = r.facility?.name ?? 'Fasilitas';
    final reporter = r.user?.name ?? 'Mahasiswa';
    if (r.slaBreached && r.isActive) {
      return (
        Icons.warning_amber_rounded,
        AppColors.danger,
        AppColors.reopenedBg,
        'SLA terlewati',
        'Laporan $fac dari $reporter telah melewati batas waktu SLA.',
        true,
      );
    }
    return switch (r.status) {
      'pending' => (
          Icons.inbox_outlined,
          AppColors.warning,
          AppColors.pendingBg,
          'Laporan baru masuk',
          '$reporter melaporkan kerusakan $fac (${r.facility?.roomSummary ?? '-'}).',
          true,
        ),
      'reopened' => (
          Icons.report_problem_outlined,
          AppColors.danger,
          AppColors.reopenedBg,
          'Laporan dibuka kembali',
          '$reporter membuka kembali laporan $fac: ${r.reopenNote ?? '-'}',
          true,
        ),
      'verified' => (
          Icons.verified_outlined,
          AppColors.primary,
          AppColors.verifiedBg,
          'Siap ditugaskan ke teknisi',
          'Laporan #${r.id} ($fac) sudah diverifikasi.',
          false,
        ),
      'in_progress' => (
          Icons.engineering_outlined,
          AppColors.primary,
          AppColors.verifiedBg,
          'Sedang dikerjakan teknisi',
          '${r.technicianName ?? 'Teknisi'} menangani $fac.',
          false,
        ),
      'done' => (
          Icons.hourglass_bottom_rounded,
          AppColors.doneFg,
          AppColors.doneBg,
          'Menunggu konfirmasi pelapor',
          'Perbaikan $fac selesai; menunggu konfirmasi $reporter.',
          false,
        ),
      _ => (
          Icons.check_circle_outline_rounded,
          AppColors.success,
          AppColors.confirmedBg,
          'Dikonfirmasi selesai',
          '$reporter mengonfirmasi perbaikan $fac telah selesai.',
          false,
        ),
    };
  }

  bool _isAlert(Report r) => (r.slaBreached && r.isActive) || r.status == 'reopened';

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<ReportProvider>();
    final allReports = [...provider.reports]
      ..sort((a, b) => (b.updatedAt ?? b.createdAt ?? DateTime(0))
          .compareTo(a.updatedAt ?? a.createdAt ?? DateTime(0)));

    var alertCount = 0;
    var pendingCount = 0;
    var processCount = 0;
    var doneCount = 0;
    var confirmedCount = 0;
    final reports = <Report>[];

    for (final r in allReports) {
      final isAlert = _isAlert(r);
      if (isAlert) alertCount++;
      switch (r.status) {
        case 'pending':
          pendingCount++;
        case 'verified':
        case 'in_progress':
          processCount++;
        case 'done':
          doneCount++;
        case 'confirmed':
          confirmedCount++;
      }

      final matches = switch (_selectedCategory) {
        'alert' => isAlert,
        'pending' => r.status == 'pending',
        'process' => r.status == 'verified' || r.status == 'in_progress',
        'done' => r.status == 'done',
        'confirmed' => r.status == 'confirmed',
        _ => true,
      };
      if (matches) reports.add(r);
    }

    final categories = [
      ('all', 'Semua', allReports.length),
      ('alert', 'Perhatian', alertCount),
      ('pending', 'Masuk', pendingCount),
      ('process', 'Diproses', processCount),
      ('done', 'Menunggu', doneCount),
      ('confirmed', 'Selesai', confirmedCount),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTabHeader(
              title: 'Notifikasi',
              badgeLabel: 'PERINGATAN & STATUS',
              initials: user?.initials ?? 'AD',
              avatarPath: user?.avatarPath,
              isLoading: provider.isLoadingList,
              onProfileTap: widget.onOpenProfile,
              actions: [
                if (widget.onOpenFacilities != null)
                  IconButton(
                    tooltip: 'Kelola Fasilitas & QR',
                    onPressed: widget.onOpenFacilities,
                    icon: Icon(Icons.qr_code_2_rounded, color: AppColors.primary),
                  ),
              ],
            ),
            const Divider(height: 1),
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final item = categories[idx];
                    final selected = _selectedCategory == item.$1;
                    final isAlertChip = item.$1 == 'alert' && item.$3 > 0;
                    return ChoiceChip(
                      label: Text(
                        '${item.$2} (${item.$3})',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : (isAlertChip ? AppColors.danger : AppColors.textPrimary),
                        ),
                      ),
                      selected: selected,
                      selectedColor: isAlertChip ? AppColors.danger : AppColors.brandBlue,
                      backgroundColor: isAlertChip ? AppColors.reopenedBg : AppColors.background,
                      side: BorderSide(
                        color: selected
                            ? (isAlertChip ? AppColors.danger : AppColors.brandBlue)
                            : (isAlertChip ? AppColors.danger : AppColors.border),
                      ),
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _selectedCategory = item.$1),
                    );
                  },
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.fetchReports(),
                child: Builder(
                  builder: (_) {
                    if (provider.isLoadingList && allReports.isEmpty) {
                      return const LoadingView();
                    }
                    if (reports.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 80),
                          EmptyStateView(
                            icon: Icons.notifications_none_rounded,
                            title: allReports.isEmpty
                                ? 'Belum ada notifikasi'
                                : 'Tidak ada notifikasi di kategori ini',
                            subtitle: allReports.isEmpty
                                ? 'Laporan dan perubahan status terbaru akan tampil di sini.'
                                : 'Pilih kategori lain untuk melihat notifikasi lainnya.',
                          ),
                        ],
                      );
                    }

                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: reports.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final report = reports[idx];
                        final (icon, color, bg, title, body, highlight) =
                            _buildNotifMeta(report);
                        final time = report.updatedAt ?? report.createdAt;
                        final timeText = time != null
                            ? AppDateFormats.fullDateTime.format(time)
                            : '-';

                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AdminReportDetailScreen(reportId: report.id),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: AppTheme.cardDecoration(),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(icon, color: color, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(title, style: AppTypography.h3),
                                            ),
                                            if (highlight)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color: AppColors.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(body, style: AppTypography.body),
                                        const SizedBox(height: 6),
                                        Text(timeText, style: AppTypography.caption),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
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
