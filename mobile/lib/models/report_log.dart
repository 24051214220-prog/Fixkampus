class LogChanger {
  final int id;
  final String name;
  final String role;

  const LogChanger({
    required this.id,
    required this.name,
    required this.role,
  });

  factory LogChanger.fromJson(Map<String, dynamic> json) {
    return LogChanger(
      id: _asInt(json['id']),
      name: (json['name'] ?? '-').toString(),
      role: (json['role'] ?? 'mahasiswa').toString(),
    );
  }
}

class ReportLog {
  final int id;
  final String status;
  final String? note;
  final LogChanger? changedBy;
  final DateTime? createdAt;

  const ReportLog({
    required this.id,
    required this.status,
    this.note,
    this.changedBy,
    this.createdAt,
  });

  factory ReportLog.fromJson(Map<String, dynamic> json) {
    final changerMap = json['changed_by'] is Map<String, dynamic>
        ? json['changed_by'] as Map<String, dynamic>
        : null;

    return ReportLog(
      id: _asInt(json['id']),
      status: (json['status'] ?? '').toString(),
      note: json['note']?.toString(),
      changedBy: changerMap != null ? LogChanger.fromJson(changerMap) : null,
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString())?.toLocal(),
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
