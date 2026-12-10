import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/app_tab_header.dart';
import '../../widgets/report_card.dart';
import 'report_detail_screen.dart';

class HomeMahasiswaScreen extends StatelessWidget {
  final VoidCallback onOpenScanQr;
  final VoidCallback onOpenHistory;
  final VoidCallback? onOpenProfile;

  const HomeMahasiswaScreen({
    super.key,
    required this.onOpenScanQr,
    required this.onOpenHistory,
    this.onOpenProfile,
  });

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi,';
    if (hour < 15) return 'Selamat siang,';
    if (hour < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  String _formattedToday() {
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final now = DateTime.now();
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final reportProvider = context.watch<ReportProvider>();
    final reports = reportProvider.reports;
    final latestReports = reports.take(5).toList();

    final firstName = (user?.name ?? 'Mahasiswa').trim().split(RegExp(r'\s+')).first;
    var inProcessCount = 0;
    var doneCount = 0;
    for (final r in reports) {
      if (r.isActive) inProcessCount++;
      if (r.status == 'done' || r.status == 'confirmed') doneCount++;
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTabHeader(
              title: 'FixKampus',
              badgeLabel: 'MAHASISWA SI UNESA',
              initials: user?.initials ?? 'FK',
              avatarPath: user?.avatarPath,
              isLoading: reportProvider.isLoadingList,
              onProfileTap: onOpenProfile,
              actions: [
                IconButton(
                  tooltip: 'Scan QR',
                  onPressed: onOpenScanQr,
                  icon: Icon(Icons.qr_code_scanner_rounded, color: AppColors.primary),
                ),
              ],
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => reportProvider.fetchReports(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.cardDecoration(),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_greetingText(), style: AppTypography.caption),
                                const SizedBox(height: 2),
                                Text(
                                  'Halo, $firstName!',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.h1,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_formattedToday()} • NIM ${user?.username ?? '-'}',
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniStatCard(
                            label: 'Total Laporan',
                            value: reports.length.toString(),
                            icon: Icons.assignment_outlined,
                            iconColor: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MiniStatCard(
                            label: 'Diproses',
                            value: inProcessCount.toString(),
                            icon: Icons.hourglass_bottom_rounded,
                            iconColor: AppColors.warning,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MiniStatCard(
                            label: 'Selesai',
                            value: doneCount.toString(),
                            icon: Icons.check_circle_outline_rounded,
                            iconColor: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Material(
                      color: AppColors.brandBlue,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: onOpenScanQr,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(38),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.qr_code_scanner_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'LAPORKAN KERUSAKAN',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFBFDBFE),
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Scan QR Fasilitas',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Pastikan Anda berada di dekat fasilitas',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFFDBEAFE),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withAlpha(38),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: AppTheme.cardDecoration(
                        color: AppColors.pendingBg,
                        borderColor: AppColors.warning.withAlpha(140),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              color: AppColors.warning, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Laporan terverifikasi lebih cepat.',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Pindai QR yang tertempel pada fasilitas.',
                                  style: AppTypography.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Laporan terbaru', style: AppTypography.h2),
                        TextButton(
                          onPressed: onOpenHistory,
                          child: const Text('Lihat semua'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (reportProvider.isLoadingList && reports.isEmpty)
                      const LoadingView()
                    else if (reportProvider.listError != null && reports.isEmpty)
                      ErrorStateView(
                        message: reportProvider.listError!,
                        onRetry: () => reportProvider.fetchReports(),
                      )
                    else if (latestReports.isEmpty)
                      const EmptyStateView(
                        icon: Icons.inbox_outlined,
                        title: 'Belum ada laporan',
                        subtitle: 'Tap Scan QR Fasilitas untuk membuat laporan baru.',
                      )
                    else
                      ...latestReports.map(
                        (report) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ReportCard(
                            report: report,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ReportDetailScreen(reportId: report.id),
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
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;

  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption.copyWith(fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value, style: AppTypography.h1),
              Icon(icon, size: 19, color: iconColor),
            ],
          ),
        ],
      ),
    );
  }
}
