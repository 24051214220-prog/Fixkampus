import 'facility.dart';
import 'report_log.dart';
import 'user.dart';

class Report {
  final int id;
  final int userId;
  final int facilityId;
  final String? photoPath;
  final String description;
  final String priority;
  final String status;
  final String? technicianName;
  final String? reopenNote;
  final DateTime? slaDeadline;
  final DateTime? slaStoppedAt;
  final bool slaBreached;
  final int slaRemainingSeconds;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final User? user;
  final Facility? facility;
  final List<ReportLog> logs;

  const Report({
    required this.id,
    required this.userId,
    required this.facilityId,
    this.photoPath,
    required this.description,
    required this.priority,
    required this.status,
    this.technicianName,
    this.reopenNote,
    this.slaDeadline,
    this.slaStoppedAt,
    required this.slaBreached,
    required this.slaRemainingSeconds,
    this.createdAt,
    this.updatedAt,
    this.user,
    this.facility,
    this.logs = const [],
  });

  bool get isSlaStopped => status == 'done' || status == 'confirmed' || slaStoppedAt != null;

  bool get isActive =>
      status == 'pending' ||
      status == 'verified' ||
      status == 'in_progress' ||
      status == 'reopened';

  factory Report.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : null;
    final facilityMap = json['facility'] is Map<String, dynamic>
        ? json['facility'] as Map<String, dynamic>
        : null;
    final rawLogs = json['logs'] is List ? json['logs'] as List : const [];

    return Report(
      id: _asInt(json['id']),
      userId: _asInt(json['user_id']),
      facilityId: _asInt(json['facility_id']),
      photoPath: json['photo_path']?.toString(),
      description: (json['description'] ?? '').toString(),
      priority: (json['priority'] ?? 'medium').toString(),
      status: (json['status'] ?? 'pending').toString(),
      technicianName: json['technician_name']?.toString(),
      reopenNote: json['reopen_note']?.toString(),
      slaDeadline: DateTime.tryParse((json['sla_deadline'] ?? '').toString())?.toLocal(),
      slaStoppedAt: DateTime.tryParse((json['sla_stopped_at'] ?? '').toString())?.toLocal(),
      slaBreached: json['sla_breached'] == true || json['sla_breached'] == 1,
      slaRemainingSeconds: _asInt(json['sla_remaining_seconds']),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString())?.toLocal(),
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString())?.toLocal(),
      user: userMap != null ? User.fromJson(userMap) : null,
      facility: facilityMap != null ? Facility.fromJson(facilityMap) : null,
      logs: rawLogs
          .whereType<Map<String, dynamic>>()
          .map(ReportLog.fromJson)
          .toList(),
    );
  }
}

class AdminDashboardStats {
  final int total;
  final int pending;
  final int verified;
  final int inProgress;
  final int done;
  final int confirmed;
  final int reopened;
  final int slaBreached;
  final double slaOnTimeRate;

  const AdminDashboardStats({
    required this.total,
    required this.pending,
    required this.verified,
    required this.inProgress,
    required this.done,
    required this.confirmed,
    required this.reopened,
    required this.slaBreached,
    required this.slaOnTimeRate,
  });

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) {
    return AdminDashboardStats(
      total: _asInt(json['total']),
      pending: _asInt(json['pending']),
      verified: _asInt(json['verified']),
      inProgress: _asInt(json['in_progress']),
      done: _asInt(json['done']),
      confirmed: _asInt(json['confirmed']),
      reopened: _asInt(json['reopened']),
      slaBreached: _asInt(json['sla_breached']),
      slaOnTimeRate: (json['sla_on_time_rate'] is num)
          ? (json['sla_on_time_rate'] as num).toDouble()
          : double.tryParse((json['sla_on_time_rate'] ?? '100').toString()) ?? 100.0,
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
