import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_state_views.dart';
import '../../widgets/google_top_loading_bar.dart';
import '../../widgets/report_detail_content.dart';

class ReportDetailScreen extends StatefulWidget {
  final int reportId;

  const ReportDetailScreen({super.key, required this.reportId});

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportProvider>().fetchReportDetail(widget.reportId);
    });
  }

  Future<void> _confirmReport() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Selesai'),
        content: const Text(
          'Apakah fasilitas sudah diperbaiki dan berfungsi normal kembali?',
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
            child: const Text('Ya, Selesai'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<ReportProvider>();
    final ok = await provider.confirmReport(widget.reportId);
    if (!mounted) return;

    if (ok) {
      await provider.fetchReports();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Laporan dikonfirmasi selesai.'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.actionError ?? 'Gagal mengonfirmasi laporan.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _reopenReport() async {
    final formKey = GlobalKey<FormState>();
    final noteCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Masih Rusak (Reopen)'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: noteCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Alasan / Catatan Kerusakan',
              hintText: 'Jelaskan masalah yang masih terjadi (min. 5 karakter)...',
            ),
            validator: (value) {
              if (value == null || value.trim().length < 5) {
                return 'Catatan minimal 5 karakter';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(120, 42),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Kirim Reopen'),
          ),
        ],
      ),
    );

    final note = noteCtrl.text;
    noteCtrl.dispose();

    if (submitted != true || !mounted) return;

    final provider = context.read<ReportProvider>();
    final ok = await provider.reopenReport(widget.reportId, note);
    if (!mounted) return;

    if (ok) {
      await provider.fetchReports();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Laporan dibuka kembali.'),
          backgroundColor: AppColors.warning,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.actionError ?? 'Gagal membuka kembali laporan.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportProvider>();
    final report = provider.selectedReport?.id == widget.reportId
        ? provider.selectedReport
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          'Detail Laporan',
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
              builder: (ctx) {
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
              child: ReportDetailContent(report: report),
            ),
          );
        },
      ),
    ),
  ],
),
      bottomNavigationBar: report != null && report.status == 'done'
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: provider.isSubmitting ? null : _reopenReport,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Tolak Hasil'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: provider.isSubmitting ? null : _confirmReport,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                        ),
                        child: provider.isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Konfirmasi Selesai'),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
