import '../core/api_client.dart';
import '../models/facility.dart';
import '../models/room.dart';

class RoomScanResult {
  final Room room;
  final List<Facility> facilities;
  final int? preselectedFacilityId;

  const RoomScanResult({
    required this.room,
    required this.facilities,
    this.preselectedFacilityId,
  });
}

class FacilityService {
  final ApiClient _client;

  FacilityService(this._client);

  Future<RoomScanResult> scanRoomQr(String qrCode) async {
    final encoded = Uri.encodeComponent(qrCode.trim());
    final json = await _client.get('/rooms/scan/$encoded');
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final roomMap = data['room'] as Map<String, dynamic>? ?? {};
    final rawFacilities = data['facilities'] is List ? data['facilities'] as List : const [];
    final preselected = data['preselected_facility_id'] is int
        ? data['preselected_facility_id'] as int
        : int.tryParse(data['preselected_facility_id']?.toString() ?? '');

    return RoomScanResult(
      room: Room.fromJson(roomMap),
      facilities: rawFacilities
          .whereType<Map<String, dynamic>>()
          .map(Facility.fromJson)
          .toList(),
      preselectedFacilityId: preselected,
    );
  }

  Future<Facility> scanQr(String qrCode) async {
    final encoded = Uri.encodeComponent(qrCode.trim());
    final json = await _client.get('/facilities/scan/$encoded');
    final data = json['data'] as Map<String, dynamic>? ?? {};
    return Facility.fromJson(data);
  }

  Future<List<Room>> getRooms() async {
    final json = await _client.get('/rooms');
    final list = json['data'] as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(Room.fromJson).toList();
  }

  Future<Room> createRoom({
    required String floor,
    required String roomNumber,
    required String name,
    String? qrCode,
  }) async {
    final json = await _client.post('/rooms', body: {
      'floor': floor.trim(),
      'room_number': roomNumber.trim(),
      'name': name.trim(),
      if (qrCode != null && qrCode.trim().isNotEmpty) 'qr_code': qrCode.trim(),
    });
    return Room.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Room> updateRoom({
    required int id,
    required String floor,
    required String roomNumber,
    required String name,
    String? qrCode,
  }) async {
    final json = await _client.put('/rooms/$id', body: {
      'floor': floor.trim(),
      'room_number': roomNumber.trim(),
      'name': name.trim(),
      if (qrCode != null && qrCode.trim().isNotEmpty) 'qr_code': qrCode.trim(),
    });
    return Room.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<void> deleteRoom(int id) async {
    await _client.delete('/rooms/$id');
  }

  Future<List<Facility>> getFacilities({
    int? roomId,
    String? status,
    String? search,
  }) async {
    final json = await _client.get('/facilities', queryParams: {
      if (roomId != null) 'room_id': roomId.toString(),
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    });
    final list = json['data'] as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(Facility.fromJson).toList();
  }

  Future<Facility> createFacility({
    required int roomId,
    required String name,
    String? category,
    String? qrCode,
    String status = 'active',
  }) async {
    final json = await _client.post('/facilities', body: {
      'room_id': roomId,
      'name': name.trim(),
      if (category != null && category.trim().isNotEmpty) 'category': category.trim(),
      if (qrCode != null && qrCode.trim().isNotEmpty) 'qr_code': qrCode.trim(),
      'status': status,
    });
    return Facility.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<Facility> updateFacility({
    required int id,
    required int roomId,
    required String name,
    String? category,
    String? qrCode,
    required String status,
  }) async {
    final json = await _client.put('/facilities/$id', body: {
      'room_id': roomId,
      'name': name.trim(),
      if (category != null && category.trim().isNotEmpty) 'category': category.trim(),
      if (qrCode != null && qrCode.trim().isNotEmpty) 'qr_code': qrCode.trim(),
      'status': status,
    });
    return Facility.fromJson(json['data'] as Map<String, dynamic>? ?? {});
  }

  Future<void> deleteFacility(int id) async {
    await _client.delete('/facilities/$id');
  }
}
