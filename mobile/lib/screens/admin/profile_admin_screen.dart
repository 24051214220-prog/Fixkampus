import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/api_config.dart';
import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/facility_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/app_tab_header.dart';
import '../../widgets/appearance_settings_card.dart';
import '../../widgets/profile_avatar_picker.dart';
import '../../widgets/server_picker_dialog.dart';
import '../shared/activity_history_screen.dart';

class ProfileAdminScreen extends StatefulWidget {
  final ScrollController? scrollController;
  final VoidCallback? onOpenReports;
  final VoidCallback? onOpenNotifications;
  final VoidCallback? onOpenFacilities;

  const ProfileAdminScreen({
    super.key,
    this.scrollController,
    this.onOpenReports,
    this.onOpenNotifications,
    this.onOpenFacilities,
  });

  @override
  State<ProfileAdminScreen> createState() => _ProfileAdminScreenState();
}

class _ProfileAdminScreenState extends State<ProfileAdminScreen> {
  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun Admin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(100, 42),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    context.read<ReportProvider>().clear();
    context.read<FacilityProvider>().clear();

    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  Future<void> _pickServer() async {
    final changed = await showServerPickerDialog(context);
    if (changed && mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Server API diubah ke ${ApiConfig.activeLabel}'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final facilityProvider = context.watch<FacilityProvider>();
    final reportProvider = context.watch<ReportProvider>();
    final facilityCount = facilityProvider.facilities.length;
    final roomCount = facilityProvider.rooms.length;
    final totalReports = reportProvider.reports.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTabHeader(
              title: 'Profil Admin',
              badgeLabel: 'PENGELOLA SISTEM',
              initials: user?.initials ?? 'AD',
              avatarPath: user?.avatarPath,
              isLoading: facilityProvider.isLoading || reportProvider.isLoadingList || auth.isLoading,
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
            Expanded(
              child: SingleChildScrollView(
                controller: widget.scrollController,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration(),
                      child: Column(
                        children: [
                          ProfileAvatarPicker(user: user),
                          const SizedBox(height: 12),
                          Text(user?.name ?? 'Admin', style: AppTypography.h2),
                          const SizedBox(height: 4),
                          Text(
                            'Admin Prodi Sistem Informasi • UNESA',
                            style: AppTypography.caption,
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoftBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.primary.withAlpha(60)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_outlined,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Admin Terverifikasi',
                                  style: AppTypography.badge.copyWith(color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.cardDecoration(),
                      child: Column(
                        children: [
                          _AdminKeyValueRow(label: 'Username', value: user?.username ?? '-'),
                          const Divider(height: 20),
                          const _AdminKeyValueRow(
                              label: 'Unit', value: 'Prodi Sistem Informasi UNESA'),
                          const Divider(height: 20),
                          const _AdminKeyValueRow(label: 'Role', value: 'Admin Pengelola'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const AppearanceSettingsCard(),
                    const SizedBox(height: 12),
                    Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                        side: BorderSide(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoftBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.dns_outlined,
                                  color: AppColors.primary, size: 20),
                            ),
                            title: Text('Server API', style: AppTypography.h3),
                            subtitle: Text(
                              ApiConfig.activeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(color: AppColors.primary),
                            ),
                            trailing: Icon(Icons.tune_rounded, color: AppColors.primary),
                            onTap: _pickServer,
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoftBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.qr_code_2_rounded,
                                  color: AppColors.primary, size: 20),
                            ),
                            title: Text('Kelola Fasilitas & QR', style: AppTypography.h3),
                            subtitle: Text(
                              '$facilityCount fasilitas • $roomCount ruangan',
                              style: AppTypography.caption,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: widget.onOpenFacilities,
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoftBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.history_rounded,
                                  color: AppColors.primary, size: 20),
                            ),
                            title: Text('Riwayat Aktivitas', style: AppTypography.h3),
                            subtitle: Text('Log per laporan / semua laporan',
                                style: AppTypography.caption),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => const ActivityHistoryScreen()),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoftBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(Icons.assignment_outlined,
                                  color: AppColors.primary, size: 20),
                            ),
                            title: Text('Semua Laporan', style: AppTypography.h3),
                            subtitle: Text('$totalReports laporan masuk',
                                style: AppTypography.caption),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: widget.onOpenReports,
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoftBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.notifications_outlined,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                            title: Text('Notifikasi', style: AppTypography.h3),
                            subtitle: Text('Aktif', style: AppTypography.caption),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: widget.onOpenNotifications,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: () => _confirmLogout(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        backgroundColor: AppColors.surface,
                        side: BorderSide(color: AppColors.danger.withAlpha(140), width: 1.2),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Keluar dari Akun'),
                    ),
                    const SizedBox(height: 14),
                    Text('FixKampus v1.2.0 • UNESA', style: AppTypography.caption),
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

class _AdminKeyValueRow extends StatelessWidget {
  final String label;
  final String value;

  const _AdminKeyValueRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppTypography.caption),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
