import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/report.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/app_tab_header.dart';
import '../../widgets/report_card.dart';
import 'report_detail_screen.dart';

class ReportHistoryScreen extends StatefulWidget {
  final VoidCallback? onOpenScanQr;
  final VoidCallback? onOpenProfile;

  const ReportHistoryScreen({
    super.key,
    this.onOpenScanQr,
    this.onOpenProfile,
  });

  @override
  State<ReportHistoryScreen> createState() => _ReportHistoryScreenState();
}

class _ReportHistoryScreenState extends State<ReportHistoryScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedFilter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<ReportProvider>();
    final reports = provider.reports;
    final query = _searchCtrl.text.trim().toLowerCase();

    final filtered = <Report>[];
    var diprosesCount = 0;
    var selesaiCount = 0;
    var reopenedCount = 0;
    var pendingCount = 0;
    var verifiedCount = 0;
    var inProgressCount = 0;

    for (final r in reports) {
      if (r.isActive) diprosesCount++;
      switch (r.status) {
        case 'pending':
          pendingCount++;
        case 'verified':
          verifiedCount++;
        case 'in_progress':
          inProgressCount++;
        case 'done':
        case 'confirmed':
          selesaiCount++;
        case 'reopened':
          reopenedCount++;
      }

      final matchesFilter = switch (_selectedFilter) {
        'active' => r.isActive,
        'done' => r.status == 'done' || r.status == 'confirmed',
        'reopened' => r.status == 'reopened',
        'pending' => r.status == 'pending',
        'verified' => r.status == 'verified',
        'in_progress' => r.status == 'in_progress',
        _ => true,
      };
      if (!matchesFilter) continue;
      if (query.isNotEmpty) {
        final match = r.description.toLowerCase().contains(query) ||
            (r.facility?.name.toLowerCase().contains(query) ?? false) ||
            (r.facility?.roomSummary.toLowerCase().contains(query) ?? false);
        if (!match) continue;
      }
      filtered.add(r);
    }

    final filterItems = [
      ('all', 'Semua', reports.length),
      ('active', 'Diproses', diprosesCount),
      ('done', 'Selesai', selesaiCount),
      ('reopened', 'Reopened', reopenedCount),
      ('pending', 'Pending', pendingCount),
      ('verified', 'Verified', verifiedCount),
      ('in_progress', 'In Progress', inProgressCount),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTabHeader(
              title: 'Laporan Saya',
              badgeLabel: 'RIWAYAT & STATUS',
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari laporan atau lokasi...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: AppColors.background,
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.clear_rounded),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: filterItems.map((item) {
                        final isSelected = _selectedFilter == item.$1;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              '${item.$2} (${item.$3})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.brandBlue,
                            backgroundColor: AppColors.surface,
                            side: BorderSide(
                              color: isSelected ? AppColors.brandBlue : AppColors.border,
                            ),
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _selectedFilter = item.$1),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _SlaLegendDot(color: AppColors.success, label: 'Aman'),
                      SizedBox(width: 14),
                      _SlaLegendDot(color: AppColors.warning, label: 'Perlu perhatian'),
                      SizedBox(width: 14),
                      _SlaLegendDot(color: AppColors.danger, label: 'Kritis / Overdue'),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => provider.fetchReports(),
                child: Builder(
                  builder: (_) {
                    if (provider.isLoadingList && reports.isEmpty) {
                      return const LoadingView();
                    }
                    if (provider.listError != null && reports.isEmpty) {
                      return ErrorStateView(
                        message: provider.listError!,
                        onRetry: () => provider.fetchReports(),
                      );
                    }
                    if (filtered.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 80),
                          EmptyStateView(
                            icon: Icons.filter_list_off_rounded,
                            title: 'Tidak ada laporan',
                            subtitle: 'Belum ada laporan untuk filter atau pencarian ini.',
                          ),
                        ],
                      );
                    }

                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final report = filtered[index];
                        return ReportCard(
                          report: report,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ReportDetailScreen(reportId: report.id),
                              ),
                            );
                          },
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

class _SlaLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _SlaLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTypography.caption.copyWith(fontSize: 11)),
      ],
    );
  }
}
