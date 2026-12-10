import '../core/api_client.dart';
import '../models/report.dart';

class AdminDashboardData {
  final AdminDashboardStats stats;
  final List<Report> recentReports;

  const AdminDashboardData({
    required this.stats,
    required this.recentReports,
  });
}

class AdminService {
  final ApiClient _client;

  AdminService(this._client);

  Future<AdminDashboardData> getDashboard() async {
    final json = await _client.get('/admin/dashboard');
    final statsMap = json['stats'] as Map<String, dynamic>? ?? {};
    final recentList = json['recent_reports'] as List? ?? [];

    return AdminDashboardData(
      stats: AdminDashboardStats.fromJson(statsMap),
      recentReports: recentList
          .whereType<Map<String, dynamic>>()
          .map(Report.fromJson)
          .toList(),
    );
  }
}
