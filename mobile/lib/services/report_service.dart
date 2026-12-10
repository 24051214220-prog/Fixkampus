import 'dart:typed_data';

import '../core/api_client.dart';
import '../models/report.dart';

class ReportService {
  final ApiClient _client;

  ReportService(this._client);

  Future<List<Report>> getReports({
    String? status,
    String? priority,
    bool? slaBreached,
    String? search,
    bool withLogs = false,
  }) async {
    final json = await _client.get('/reports', queryParams: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (priority != null && priority.isNotEmpty) 'priority': priority,
      if (slaBreached != null) 'sla_breached': slaBreached ? '1' : '0',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (withLogs) 'with_logs': '1',
    });
    final list = json['data'] as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(Report.fromJson).toList();
  }

  Future<Report> getReportDetail(int id) async {
    final json = await _client.get('/reports/$id');
    return Report.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Report> submitReport({
    required int facilityId,
    required String description,
    required String priority,
    required Uint8List photoBytes,
    String photoFilename = 'report.jpg',
  }) async {
    final json = await _client.multipartPost(
      '/reports',
      fields: {
        'facility_id': facilityId.toString(),
        'description': description.trim(),
        'priority': priority,
      },
      fileField: 'photo',
      bytes: photoBytes,
      filename: photoFilename,
    );
    return Report.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Report> verifyReport(int id) async {
    final json = await _client.post('/reports/$id/verify');
    return Report.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Report> assignTechnician(int id, String technicianName) async {
    final json = await _client.post('/reports/$id/assign', body: {
      'technician_name': technicianName.trim(),
    });
    return Report.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Report> markDone(int id) async {
    final json = await _client.post('/reports/$id/done');
    return Report.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Report> confirmReport(int id) async {
    final json = await _client.post('/reports/$id/confirm');
    return Report.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Report> reopenReport(int id, String reopenNote) async {
    final json = await _client.post('/reports/$id/reopen', body: {
      'reopen_note': reopenNote.trim(),
    });
    return Report.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }
}
