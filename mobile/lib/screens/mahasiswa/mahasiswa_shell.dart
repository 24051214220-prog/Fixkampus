import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/report_provider.dart';
import 'home_mahasiswa_screen.dart';
import 'notifications_mahasiswa_screen.dart';
import 'profile_mahasiswa_screen.dart';
import 'report_history_screen.dart';
import 'scan_qr_screen.dart';

class MahasiswaShell extends StatefulWidget {
  const MahasiswaShell({super.key});

  @override
  State<MahasiswaShell> createState() => _MahasiswaShellState();
}

class _MahasiswaShellState extends State<MahasiswaShell> {
  int _currentIndex = 0;
  final ScrollController _profileScrollCtrl = ScrollController();

  @override
  void dispose() {
    _profileScrollCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportProvider>().fetchReports();
    });
  }

  Future<void> _openScanQr() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ScanQrScreen()),
    );
    if (mounted) {
      context.read<ReportProvider>().fetchReports();
    }
  }

  void _openProfileTab() {
    setState(() => _currentIndex = 3);
    if (_profileScrollCtrl.hasClients) {
      _profileScrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingConfirmCount = context
        .watch<ReportProvider>()
        .reports
        .where((r) => r.status == 'done')
        .length;

    final pages = [
      HomeMahasiswaScreen(
        onOpenScanQr: _openScanQr,
        onOpenHistory: () => setState(() => _currentIndex = 1),
        onOpenProfile: _openProfileTab,
      ),
      ReportHistoryScreen(
        onOpenScanQr: _openScanQr,
        onOpenProfile: _openProfileTab,
      ),
      NotificationsMahasiswaScreen(
        onOpenScanQr: _openScanQr,
        onOpenProfile: _openProfileTab,
      ),
      ProfileMahasiswaScreen(
        scrollController: _profileScrollCtrl,
        onOpenScanQr: _openScanQr,
        onOpenHistory: () => setState(() => _currentIndex = 1),
        onOpenNotifications: () => setState(() => _currentIndex = 2),
      ),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primarySoftBg,
          onDestinationSelected: (idx) {
            if (idx == 3) {
              _openProfileTab();
            } else {
              setState(() => _currentIndex = idx);
            }
          },
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment_rounded, color: AppColors.primary),
              label: 'Laporan',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: pendingConfirmCount > 0,
                label: Text('$pendingConfirmCount'),
                child: const Icon(Icons.notifications_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: pendingConfirmCount > 0,
                label: Text('$pendingConfirmCount'),
                child: Icon(Icons.notifications_rounded, color: AppColors.primary),
              ),
              label: 'Notifikasi',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
