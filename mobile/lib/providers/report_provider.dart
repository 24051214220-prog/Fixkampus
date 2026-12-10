import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/report.dart';
import '../services/admin_service.dart';
import '../services/report_service.dart';

class ReportProvider extends ChangeNotifier {
  final ReportService _reportService;
  final AdminService _adminService;

  ReportProvider(ApiClient client)
      : _reportService = ReportService(client),
        _adminService = AdminService(client);

  List<Report> _reports = [];
  Report? _selectedReport;
  AdminDashboardStats? _dashboardStats;
  List<Report> _recentReports = [];

  bool _isLoadingList = false;
  bool _isLoadingDetail = false;
  bool _isSubmitting = false;
  bool _isLoadingDashboard = false;

  String? _listError;
  String? _detailError;
  String? _dashboardError;
  String? _actionError;

  List<Report> get reports => _reports;
  Report? get selectedReport => _selectedReport;
  AdminDashboardStats? get dashboardStats => _dashboardStats;
  List<Report> get recentReports => _recentReports;

  bool get isLoadingList => _isLoadingList;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isSubmitting => _isSubmitting;
  bool get isLoadingDashboard => _isLoadingDashboard;

  String? get listError => _listError;
  String? get detailError => _detailError;
  String? get dashboardError => _dashboardError;
  String? get actionError => _actionError;

  int get activeReportsCount => _reports.where((r) => r.isActive).length;

  Future<void> fetchReports({
    String? status,
    String? priority,
    bool? slaBreached,
    String? search,
    bool withLogs = false,
  }) async {
    _isLoadingList = true;
    _listError = null;
    notifyListeners();

    try {
      _reports = await _reportService.getReports(
        status: status,
        priority: priority,
        slaBreached: slaBreached,
        search: search,
        withLogs: withLogs,
      );
    } on ApiException catch (e) {
      _listError = e.message;
    } catch (_) {
      _listError = 'Gagal memuat daftar laporan.';
    } finally {
      _isLoadingList = false;
      notifyListeners();
    }
  }

  Future<void> fetchDashboard() async {
    _isLoadingDashboard = true;
    _dashboardError = null;
    notifyListeners();

    try {
      final data = await _adminService.getDashboard();
      _dashboardStats = data.stats;
      _recentReports = data.recentReports;
    } on ApiException catch (e) {
      _dashboardError = e.message;
    } catch (_) {
      _dashboardError = 'Gagal memuat dashboard admin.';
    } finally {
      _isLoadingDashboard = false;
      notifyListeners();
    }
  }

  Future<Report?> fetchReportDetail(int id) async {
    _isLoadingDetail = true;
    _detailError = null;
    notifyListeners();

    try {
      final detail = await _reportService.getReportDetail(id);
      _selectedReport = detail;
      _replaceInLists(detail);
      return detail;
    } on ApiException catch (e) {
      _detailError = e.message;
      return null;
    } catch (_) {
      _detailError = 'Gagal memuat detail laporan.';
      return null;
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  Future<Report?> submitReport({
    required int facilityId,
    required String description,
    required String priority,
    required Uint8List photoBytes,
    String photoFilename = 'report.jpg',
  }) async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      final created = await _reportService.submitReport(
        facilityId: facilityId,
        description: description,
        priority: priority,
        photoBytes: photoBytes,
        photoFilename: photoFilename,
      );
      _reports = [created, ..._reports];
      return created;
    } on ApiException catch (e) {
      _actionError = e.message;
      return null;
    } catch (_) {
      _actionError = 'Gagal mengirim laporan.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> verifyReport(int id) => _runWorkflowAction(() => _reportService.verifyReport(id));

  Future<bool> assignTechnician(int id, String technicianName) =>
      _runWorkflowAction(() => _reportService.assignTechnician(id, technicianName));

  Future<bool> markDone(int id) => _runWorkflowAction(() => _reportService.markDone(id));

  Future<bool> confirmReport(int id) => _runWorkflowAction(() => _reportService.confirmReport(id));

  Future<bool> reopenReport(int id, String reopenNote) =>
      _runWorkflowAction(() => _reportService.reopenReport(id, reopenNote));

  Future<bool> _runWorkflowAction(Future<Report> Function() action) async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      final updated = await action();
      _selectedReport = updated;
      _replaceInLists(updated);
      return true;
    } on ApiException catch (e) {
      _actionError = e.message;
      return false;
    } catch (_) {
      _actionError = 'Gagal memproses perubahan status laporan.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void _replaceInLists(Report updated) {
    _reports = _reports.map((r) => r.id == updated.id ? updated : r).toList();
    _recentReports = _recentReports.map((r) => r.id == updated.id ? updated : r).toList();
  }

  void clear() {
    _reports = [];
    _selectedReport = null;
    _dashboardStats = null;
    _recentReports = [];
    _listError = null;
    _detailError = null;
    _dashboardError = null;
    _actionError = null;
    notifyListeners();
  }
}
