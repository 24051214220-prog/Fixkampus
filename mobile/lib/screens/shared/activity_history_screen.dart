import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/date_formats.dart';
import '../../models/report.dart';
import '../../models/report_log.dart';
import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/google_top_loading_bar.dart';
import '../admin/admin_report_detail_screen.dart';
import '../mahasiswa/report_detail_screen.dart';

class ActivityHistoryScreen extends StatefulWidget {
  final int? initialReportId;

  const ActivityHistoryScreen({super.key, this.initialReportId});

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen> {
  final _searchCtrl = TextEditingController();
  int? _selectedReportId;
  bool _isHydratingLogs = false;
  final Map<int, List<ReportLog>> _logsByReportId = {};

  @override
  void initState() {
    super.initState();
    _selectedReportId = widget.initialReportId;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLogs());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLogs() async {
    final provider = context.read<ReportProvider>();
    setState(() => _isHydratingLogs = true);

    if (_selectedReportId != null) {
      if (provider.reports.isEmpty) {
        await provider.fetchReports();
      }
      final detail = await provider.fetchReportDetail(_selectedReportId!);
      if (detail != null) {
        _logsByReportId[detail.id] = detail.logs;
      }
    } else {
      await provider.fetchReports(withLogs: true);
      for (final r in provider.reports) {
        _logsByReportId[r.id] = r.logs;
      }
    }

    if (mounted) {
      setState(() => _isHydratingLogs = false);
    }
  }

  Future<void> _selectReport(int? reportId) async {
    setState(() => _selectedReportId = reportId);
    if (reportId != null && !_logsByReportId.containsKey(reportId)) {
      setState(() => _isHydratingLogs = true);
      final detail = await context.read<ReportProvider>().fetchReportDetail(reportId);
      if (detail != null) {
        _logsByReportId[detail.id] = detail.logs;
      }
      if (mounted) setState(() => _isHydratingLogs = false);
    } else if (reportId == null) {
      await _loadLogs();
    }
  }

  (IconData icon, String title) _metaForLog(ReportLog log) {
    return switch (log.status) {
      'confirmed' => (Icons.check_circle_outline_rounded, 'Konfirmasi perbaikan diterima'),
      'done' => (Icons.engineering_outlined, 'Status diperbarui'),
      'in_progress' => (Icons.person_add_alt_1_outlined, 'Petugas ditugaskan'),
      'verified' => (Icons.verified_outlined, 'Laporan diverifikasi'),
      'reopened' => (Icons.report_problem_outlined, 'Laporan dibuka kembali'),
      _ => (Icons.send_outlined, 'Laporan dikirim'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final isAdmin = context.watch<AuthProvider>().user?.isAdmin ?? false;
    final reports = provider.reports;
    final reportMap = {for (final r in reports) r.id: r};

    final entries = <_ActivityEntry>[];
    final sourceIds = _selectedReportId != null
        ? [_selectedReportId!]
        : reports.map((r) => r.id).toList();

    for (final rid in sourceIds) {
      final r = reportMap[rid];
      final logs = _logsByReportId[rid] ?? r?.logs ?? const [];
      for (final log in logs) {
        entries.add(_ActivityEntry(reportId: rid, report: r, log: log));
      }
    }

    entries.sort((a, b) => (b.log.createdAt ?? DateTime(0))
        .compareTo(a.log.createdAt ?? DateTime(0)));

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? entries
        : entries.where((e) {
            final (_, title) = _metaForLog(e.log);
            final hay = [
              title,
              e.log.note ?? '',
              e.log.changedBy?.name ?? '',
              e.report?.facility?.name ?? '',
              '#fk-${e.reportId.toString().padLeft(4, '0')}',
            ].join(' ').toLowerCase();
            return hay.contains(query);
          }).toList();

    final monthFmt = AppDateFormats.monthYear;
    final timeFmt = AppDateFormats.activityTime;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          'Riwayat Aktivitas',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          GoogleTopLoadingBar(isLoading: _isHydratingLogs || provider.isLoadingList),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari aktivitas...',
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
                DropdownButtonFormField<int?>(
                  initialValue: reports.any((r) => r.id == _selectedReportId)
                      ? _selectedReportId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Laporan',
                    prefixIcon: Icon(Icons.filter_alt_outlined),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Semua Laporan'),
                    ),
                    ...reports.map(
                      (r) => DropdownMenuItem<int?>(
                        value: r.id,
                        child: Text(
                          '#FK-${r.id.toString().padLeft(4, '0')} • ${r.facility?.name ?? 'Fasilitas'} (${r.facility?.roomSummary ?? '-'})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: _selectReport,
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadLogs,
              child: Builder(
                builder: (_) {
                  if (_isHydratingLogs && filtered.isEmpty) {
                    return const LoadingView(message: 'Memuat riwayat aktivitas...');
                  }
                  if (filtered.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 80),
                        EmptyStateView(
                          icon: Icons.history_toggle_off_rounded,
                          title: 'Belum ada aktivitas',
                          subtitle: 'Pilih laporan lain atau ubah kata kunci pencarian.',
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    itemBuilder: (_, index) {
                      final item = filtered[index];
                      final (icon, title) = _metaForLog(item.log);
                      final isLast = index == filtered.length - 1;
                      final monthLabel = item.log.createdAt != null
                          ? monthFmt.format(item.log.createdAt!).toUpperCase()
                          : 'AKTIVITAS';
                      final prevMonthLabel = index > 0 && filtered[index - 1].log.createdAt != null
                          ? monthFmt.format(filtered[index - 1].log.createdAt!).toUpperCase()
                          : null;
                      final showMonthHeader = index == 0 || monthLabel != prevMonthLabel;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (showMonthHeader) ...[
                            if (index > 0) const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                monthLabel,
                                style: AppTypography.caption.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                          ],
                          InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => isAdmin
                                      ? AdminReportDetailScreen(reportId: item.reportId)
                                      : ReportDetailScreen(reportId: item.reportId),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 40,
                                    child: Column(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: AppColors.primarySoftBg,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(icon, color: AppColors.primary, size: 18),
                                        ),
                                        if (!isLast)
                                          Expanded(
                                            child: Container(
                                              width: 1.5,
                                              margin: const EdgeInsets.symmetric(vertical: 4),
                                              color: AppColors.border,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  title,
                                                  style: AppTypography.h3.copyWith(fontSize: 14.5),
                                                ),
                                              ),
                                              Text(
                                                '#FK-${item.reportId.toString().padLeft(4, '0')}',
                                                style: AppTypography.caption.copyWith(
                                                  color: AppColors.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (item.log.note != null &&
                                              item.log.note!.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(item.log.note!, style: AppTypography.body),
                                          ],
                                          const SizedBox(height: 4),
                                          Text(
                                            '${item.log.createdAt != null ? timeFmt.format(item.log.createdAt!) : '-'} • ${item.log.changedBy?.name ?? 'Sistem'}',
                                            style: AppTypography.caption,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityEntry {
  final int reportId;
  final Report? report;
  final ReportLog log;

  const _ActivityEntry({
    required this.reportId,
    required this.report,
    required this.log,
  });
}
