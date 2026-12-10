class Room {
  final int id;
  final String floor;
  final String roomNumber;
  final String name;
  final String qrCode;
  final int facilitiesCount;

  const Room({
    required this.id,
    required this.floor,
    required this.roomNumber,
    required this.name,
    this.qrCode = '',
    this.facilitiesCount = 0,
  });

  String get displayLabel => '$floor • $roomNumber';

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: _asInt(json['id']),
      floor: (json['floor'] ?? '').toString(),
      roomNumber: (json['room_number'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      qrCode: (json['qr_code'] ?? '').toString(),
      facilitiesCount: _asInt(json['facilities_count']),
    );
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
