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

class AdminReportsScreen extends StatefulWidget {
  final String initialStatus;
  final int filterVersion;
  final VoidCallback? onOpenFacilities;
  final VoidCallback? onOpenProfile;

  const AdminReportsScreen({
    super.key,
    this.initialStatus = '',
    this.filterVersion = 0,
    this.onOpenFacilities,
    this.onOpenProfile,
  });

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  final _searchCtrl = TextEditingController();
  late String _selectedStatus;
  bool _onlyOverdue = false;
  bool _sortByNearestSla = true;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatus;
  }

  @override
  void didUpdateWidget(covariant AdminReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filterVersion != widget.filterVersion) {
      setState(() {
        _selectedStatus = widget.initialStatus;
        _onlyOverdue = false;
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    await context.read<ReportProvider>().fetchReports(
          status: _selectedStatus.isEmpty ? null : _selectedStatus,
          slaBreached: _onlyOverdue ? true : null,
          search: _searchCtrl.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final provider = context.watch<ReportProvider>();
    final all = provider.reports;
    final query = _searchCtrl.text.trim().toLowerCase();

    final filtered = <Report>[];
    var pendingCount = 0;
    var verifiedCount = 0;
    var inProgressCount = 0;
    var doneCount = 0;
    var confirmedCount = 0;
    var reopenedCount = 0;
    var overdueCount = 0;

    for (final r in all) {
      switch (r.status) {
        case 'pending':
          pendingCount++;
        case 'verified':
          verifiedCount++;
        case 'in_progress':
          inProgressCount++;
        case 'done':
          doneCount++;
        case 'confirmed':
          confirmedCount++;
        case 'reopened':
          reopenedCount++;
      }
      if (r.slaBreached) overdueCount++;

      if (_selectedStatus.isNotEmpty && r.status != _selectedStatus) continue;
      if (_onlyOverdue && !r.slaBreached) continue;
      if (query.isNotEmpty) {
        final match = r.description.toLowerCase().contains(query) ||
            (r.facility?.name.toLowerCase().contains(query) ?? false) ||
            (r.facility?.roomSummary.toLowerCase().contains(query) ?? false) ||
            (r.user?.name.toLowerCase().contains(query) ?? false) ||
            (r.technicianName?.toLowerCase().contains(query) ?? false);
        if (!match) continue;
      }
      filtered.add(r);
    }

    if (_sortByNearestSla && filtered.length > 1) {
      filtered.sort((a, b) {
        if (a.isSlaStopped != b.isSlaStopped) {
          return a.isSlaStopped ? 1 : -1;
        }
        return a.slaRemainingSeconds.compareTo(b.slaRemainingSeconds);
      });
    }

    final statusFilters = [
      ('', 'Semua', all.length),
      ('pending', 'Masuk', pendingCount),
      ('verified', 'Diverifikasi', verifiedCount),
      ('in_progress', 'Dikerjakan', inProgressCount),
      ('done', 'Menunggu', doneCount),
      ('confirmed', 'Selesai', confirmedCount),
      ('reopened', 'Reopened', reopenedCount),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTabHeader(
              title: 'Laporan Masuk',
              badgeLabel: 'ANTREAN & SLA',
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _reload(),
                    decoration: InputDecoration(
                      hintText: 'Cari laporan, pelapor, lokasi...',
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
                      children: [
                        ...statusFilters.map((item) {
                          final isSelected = !_onlyOverdue && _selectedStatus == item.$1;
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
                              onSelected: (_) => setState(() {
                                _onlyOverdue = false;
                                _selectedStatus = item.$1;
                              }),
                            ),
                          );
                        }),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(
                              'Overdue ($overdueCount)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _onlyOverdue ? Colors.white : AppColors.danger,
                              ),
                            ),
                            selected: _onlyOverdue,
                            selectedColor: AppColors.danger,
                            backgroundColor: AppColors.reopenedBg,
                            side: BorderSide(color: AppColors.danger),
                            showCheckmark: false,
                            onSelected: (val) => setState(() => _onlyOverdue = val),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Menampilkan ${filtered.length} laporan',
                        style: AppTypography.caption,
                      ),
                      InkWell(
                        onTap: () => setState(() => _sortByNearestSla = !_sortByNearestSla),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          child: Row(
                            children: [
                              Icon(Icons.sort_rounded, size: 16, color: AppColors.primary),
                              const SizedBox(width: 4),
                              Text(
                                _sortByNearestSla ? 'SLA terdekat' : 'Terbaru',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _reload,
                child: Builder(
                  builder: (_) {
                    if (provider.isLoadingList && all.isEmpty) {
                      return const LoadingView();
                    }
                    if (provider.listError != null && all.isEmpty) {
                      return ErrorStateView(
                        message: provider.listError!,
                        onRetry: _reload,
                      );
                    }
                    if (filtered.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 80),
                          EmptyStateView(
                            icon: Icons.search_off_rounded,
                            title: 'Tidak ada laporan cocok',
                            subtitle: 'Ubah kata kunci pencarian atau filter status.',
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
                          showReporter: true,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AdminReportDetailScreen(reportId: report.id),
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
