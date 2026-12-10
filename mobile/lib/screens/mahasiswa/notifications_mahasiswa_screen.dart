import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/date_formats.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/app_tab_header.dart';
import 'report_detail_screen.dart';

class NotificationsMahasiswaScreen extends StatefulWidget {
  final VoidCallback? onOpenScanQr;
  final VoidCallback? onOpenProfile;

  const NotificationsMahasiswaScreen({
    super.key,
    this.onOpenScanQr,
    this.onOpenProfile,
  });

  @override
  State<NotificationsMahasiswaScreen> createState() =>
      _NotificationsMahasiswaScreenState();
}

class _NotificationsMahasiswaScreenState extends State<NotificationsMahasiswaScreen> {
  String _selectedCategory = 'all';

  (IconData icon, Color color, Color bg, String title, String body, bool highlight)
      _buildNotifMeta(Report r) {
    final fac = r.facility?.name ?? 'Fasilitas';
    return switch (r.status) {
      'done' => (
          Icons.check_circle_outline_rounded,
          AppColors.success,
          AppColors.confirmedBg,
          'Perbaikan selesai',
          'Perbaikan $fac telah selesai. Konfirmasi hasil perbaikan sekarang.',
          true,
        ),
      'in_progress' => (
          Icons.engineering_outlined,
          AppColors.primary,
          AppColors.verifiedBg,
          'Petugas ditugaskan',
          '${r.technicianName ?? 'Teknisi'} ditugaskan memperbaiki $fac.',
          true,
        ),
      'verified' => (
          Icons.verified_outlined,
          AppColors.primary,
          AppColors.verifiedBg,
          'Laporan diverifikasi',
          'Laporan #${r.id} ($fac) telah diverifikasi oleh Admin Prodi.',
          false,
        ),
      'reopened' => (
          Icons.report_problem_outlined,
          AppColors.danger,
          AppColors.reopenedBg,
          'Laporan dibuka kembali',
          'Laporan #${r.id} ($fac) menunggu penugasan ulang teknisi.',
          true,
        ),
      'confirmed' => (
          Icons.task_alt_rounded,
          AppColors.success,
          AppColors.confirmedBg,
          'Laporan selesai & dikonfirmasi',
          'Terima kasih, laporan $fac telah Anda konfirmasi selesai.',
          false,
        ),
      _ => (
          Icons.schedule_rounded,
          r.slaBreached ? AppColors.danger : AppColors.warning,
          r.slaBreached ? AppColors.reopenedBg : AppColors.pendingBg,
          r.slaBreached ? 'SLA terlewati' : 'Menunggu verifikasi',
          'Laporan $fac telah diterima dan sedang menunggu verifikasi Admin.',
          r.slaBreached,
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

    var needConfirmCount = 0;
    var pendingCount = 0;
    var processCount = 0;
    var confirmedCount = 0;
    var alertCount = 0;
    final reports = <Report>[];

    for (final r in allReports) {
      final isAlert = _isAlert(r);
      if (isAlert) alertCount++;
      switch (r.status) {
        case 'done':
          needConfirmCount++;
        case 'pending':
          pendingCount++;
        case 'verified':
        case 'in_progress':
          processCount++;
        case 'confirmed':
          confirmedCount++;
      }

      final matches = switch (_selectedCategory) {
        'done' => r.status == 'done',
        'pending' => r.status == 'pending',
        'process' => r.status == 'verified' || r.status == 'in_progress',
        'confirmed' => r.status == 'confirmed',
        'alert' => isAlert,
        _ => true,
      };
      if (matches) reports.add(r);
    }

    final categories = [
      ('all', 'Semua', allReports.length),
      ('done', 'Perlu Konfirmasi', needConfirmCount),
      ('process', 'Diproses', processCount),
      ('pending', 'Menunggu', pendingCount),
      ('confirmed', 'Selesai', confirmedCount),
      ('alert', 'Kendala/SLA', alertCount),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTabHeader(
              title: 'Notifikasi',
              badgeLabel: 'PEMBARUAN LAPORAN',
              initials: user?.initials ?? 'FK',
              avatarPath: user?.avatarPath,
              isLoading: provider.isLoadingList,
              onProfileTap: widget.onOpenProfile,
              actions: [
                if (widget.onOpenScanQr != null)
                  IconButton(
                    tooltip: 'Scan QR',
                    onPressed: widget.onOpenScanQr,
                    icon: Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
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
                                ? 'Pembaruan status laporan Anda akan muncul di sini.'
                                : 'Pilih kategori lain untuk melihat pembaruan laporan lainnya.',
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
                                  builder: (_) => ReportDetailScreen(reportId: report.id),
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
