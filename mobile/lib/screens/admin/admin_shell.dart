import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/facility_provider.dart';
import '../../providers/report_provider.dart';
import 'admin_reports_screen.dart';
import 'dashboard_admin_screen.dart';
import 'manage_facilities_screen.dart';
import 'notifications_admin_screen.dart';
import 'profile_admin_screen.dart';
import 'sla_monitoring_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;
  String _reportsFilter = '';
  int _reportsFilterVersion = 0;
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
      context.read<ReportProvider>().fetchDashboard();
      context.read<ReportProvider>().fetchReports();
      context.read<FacilityProvider>().fetchAll();
    });
  }

  void _openManageFacilities() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ManageFacilitiesScreen()),
    );
  }

  void _openReportsWithStatus(String status) {
    setState(() {
      _reportsFilter = status;
      _reportsFilterVersion++;
      _currentIndex = 1;
    });
  }

  void _openSlaMonitoring() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SlaMonitoringScreen()),
    );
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
    final actionNeededCount = context
        .watch<ReportProvider>()
        .reports
        .where((r) => r.status == 'pending' || r.status == 'reopened' || r.slaBreached)
        .length;

    final pages = [
      DashboardAdminScreen(
        onViewAllReports: () => _openReportsWithStatus(''),
        onFilterReportsByStatus: _openReportsWithStatus,
        onOpenSlaMonitoring: _openSlaMonitoring,
        onOpenFacilities: _openManageFacilities,
        onOpenProfile: _openProfileTab,
      ),
      AdminReportsScreen(
        initialStatus: _reportsFilter,
        filterVersion: _reportsFilterVersion,
        onOpenFacilities: _openManageFacilities,
        onOpenProfile: _openProfileTab,
      ),
      NotificationsAdminScreen(
        onOpenFacilities: _openManageFacilities,
        onOpenProfile: _openProfileTab,
      ),
      ProfileAdminScreen(
        scrollController: _profileScrollCtrl,
        onOpenReports: () => _openReportsWithStatus(''),
        onOpenNotifications: () => setState(() => _currentIndex = 2),
        onOpenFacilities: _openManageFacilities,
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
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded, color: AppColors.primary),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment_rounded, color: AppColors.primary),
              label: 'Laporan',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: actionNeededCount > 0,
                label: Text('$actionNeededCount'),
                child: const Icon(Icons.notifications_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: actionNeededCount > 0,
                label: Text('$actionNeededCount'),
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
