import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/report.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/google_top_loading_bar.dart';
import '../../widgets/report_detail_content.dart';

class AdminReportDetailScreen extends StatefulWidget {
  final int reportId;

  const AdminReportDetailScreen({super.key, required this.reportId});

  @override
  State<AdminReportDetailScreen> createState() => _AdminReportDetailScreenState();
}

class _AdminReportDetailScreenState extends State<AdminReportDetailScreen> {
  final _assignFormKey = GlobalKey<FormState>();
  final _techCtrl = TextEditingController();
  int? _prefilledForReportVersion;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final report = await context.read<ReportProvider>().fetchReportDetail(widget.reportId);
      if (mounted && report != null) {
        _syncTechPrefill(report);
      }
    });
  }

  @override
  void dispose() {
    _techCtrl.dispose();
    super.dispose();
  }

  void _syncTechPrefill(Report report) {
    final versionKey = Object.hash(report.id, report.status, report.technicianName);
    if (_prefilledForReportVersion == versionKey) return;
    _prefilledForReportVersion = versionKey;

    if (report.status == 'reopened' &&
        report.technicianName != null &&
        report.technicianName!.isNotEmpty) {
      _techCtrl.text = report.technicianName!;
    } else if (report.status == 'verified' && _techCtrl.text.isEmpty) {
      _techCtrl.text = '';
    }
  }

  Future<void> _refreshAllAfterAction(String successMsg) async {
    final provider = context.read<ReportProvider>();
    await Future.wait([
      provider.fetchDashboard(),
      provider.fetchReports(),
    ]);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(successMsg), backgroundColor: AppColors.success),
    );
  }

  void _showError(String? message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message ?? 'Tindakan gagal diproses.'),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  Future<void> _verify() async {
    final provider = context.read<ReportProvider>();
    final ok = await provider.verifyReport(widget.reportId);
    if (!mounted) return;
    if (ok) {
      await _refreshAllAfterAction('Laporan berhasil diverifikasi.');
    } else {
      _showError(provider.actionError);
    }
  }

  Future<void> _assign() async {
    if (!_assignFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final provider = context.read<ReportProvider>();
    final ok = await provider.assignTechnician(widget.reportId, _techCtrl.text);
    if (!mounted) return;
    if (ok) {
      await _refreshAllAfterAction('Teknisi berhasil ditugaskan.');
    } else {
      _showError(provider.actionError);
    }
  }

  Future<void> _markDone() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tandai Selesai'),
        content: const Text(
          'Timer SLA akan dihentikan dan laporan menunggu konfirmasi mahasiswa. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              minimumSize: const Size(110, 42),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Tandai Done'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<ReportProvider>();
    final ok = await provider.markDone(widget.reportId);
    if (!mounted) return;
    if (ok) {
      await _refreshAllAfterAction('Laporan ditandai selesai.');
    } else {
      _showError(provider.actionError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final report = provider.selectedReport?.id == widget.reportId
        ? provider.selectedReport
        : null;

    if (report != null) {
      _syncTechPrefill(report);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          'Detail Tugas',
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: Column(
        children: [
          GoogleTopLoadingBar(
            isLoading: provider.isLoadingDetail || provider.isSubmitting,
          ),
          Expanded(
            child: Builder(
              builder: (_) {
          if (provider.isLoadingDetail && report == null) {
            return const LoadingView();
          }
          if (provider.detailError != null && report == null) {
            return ErrorStateView(
              message: provider.detailError!,
              onRetry: () => provider.fetchReportDetail(widget.reportId),
            );
          }
          if (report == null) {
            return const EmptyStateView(
              icon: Icons.assignment_late_outlined,
              title: 'Laporan tidak ditemukan',
              subtitle: 'Silakan muat ulang halaman.',
            );
          }

          return RefreshIndicator(
            onRefresh: () => provider.fetchReportDetail(widget.reportId),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ReportDetailContent(report: report, showReporter: true),
                  const SizedBox(height: 16),
                  _buildActionPanel(report, provider.isSubmitting),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    ),
  ],
),
);
  }

  Widget _buildActionPanel(Report report, bool isSubmitting) {
    if (report.status == 'pending') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tindakan Admin', style: AppTypography.h3),
            const SizedBox(height: 6),
            Text(
              'Verifikasi laporan ini sebelum menugaskan teknisi.',
              style: AppTypography.caption,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: isSubmitting ? null : _verify,
              icon: const Icon(Icons.verified_outlined),
              label: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('Verify Report'),
            ),
          ],
        ),
      );
    }

    if (report.status == 'verified' || report.status == 'reopened') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecoration(),
        child: Form(
          key: _assignFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                report.status == 'reopened' ? 'Assign Ulang Teknisi' : 'Tugaskan Teknisi',
                style: AppTypography.h3,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _techCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Teknisi',
                  hintText: 'Contoh: Pak Budi - Teknisi Gedung',
                  prefixIcon: Icon(Icons.engineering_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 2) {
                    return 'Nama teknisi minimal 2 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: isSubmitting ? null : _assign,
                icon: const Icon(Icons.assignment_ind_outlined),
                label: isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text('Assign Teknisi'),
              ),
            ],
          ),
        ),
      );
    }

    if (report.status == 'in_progress') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Penyelesaian Perbaikan', style: AppTypography.h3),
            const SizedBox(height: 6),
            Text(
              'Teknisi bertugas: ${report.technicianName ?? '-'}',
              style: AppTypography.body,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: isSubmitting ? null : _markDone,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('Tandai Selesai & Ajukan Konfirmasi'),
            ),
          ],
        ),
      );
    }

    if (report.status == 'done') {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.cardDecoration(
          color: AppColors.verifiedBg,
          borderColor: AppColors.primaryLight.withAlpha(80),
        ),
        child: Row(
          children: [
            Icon(Icons.hourglass_bottom_rounded, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Menunggu konfirmasi dari mahasiswa pelapor.',
                style: AppTypography.body,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(
        color: AppColors.confirmedBg,
        borderColor: AppColors.success.withAlpha(80),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_rounded, color: AppColors.success),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Laporan telah selesai dan dikonfirmasi pelapor.',
              style: AppTypography.body,
            ),
          ),
        ],
      ),
    );
  }
}
