import 'room.dart';

class Facility {
  final int id;
  final int roomId;
  final String name;
  final String category;
  final String qrCode;
  final String status;
  final Room? room;

  const Facility({
    required this.id,
    required this.roomId,
    required this.name,
    required this.category,
    required this.qrCode,
    required this.status,
    this.room,
  });

  bool get isActive => status == 'active';

  String get roomSummary {
    if (room == null) return '-';
    return '${room!.floor} • ${room!.roomNumber}';
  }

  factory Facility.fromJson(Map<String, dynamic> json) {
    final roomMap = json['room'] is Map<String, dynamic>
        ? json['room'] as Map<String, dynamic>
        : null;

    return Facility(
      id: _asInt(json['id']),
      roomId: _asInt(json['room_id'] ?? roomMap?['id']),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'Umum').toString(),
      qrCode: (json['qr_code'] ?? '').toString(),
      status: (json['status'] ?? 'active').toString(),
      room: roomMap != null ? Room.fromJson(roomMap) : null,
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
