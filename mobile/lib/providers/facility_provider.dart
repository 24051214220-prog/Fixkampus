import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/facility.dart';
import '../models/room.dart';
import '../services/facility_service.dart';

class FacilityProvider extends ChangeNotifier {
  final FacilityService _facilityService;

  FacilityProvider(ApiClient client) : _facilityService = FacilityService(client);

  List<Room> _rooms = [];
  List<Facility> _facilities = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<Room> get rooms => _rooms;
  List<Facility> get facilities => _facilities;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  Future<RoomScanResult?> scanRoomQr(String qrCode) async {
    _errorMessage = null;
    try {
      return await _facilityService.scanRoomQr(qrCode);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal memvalidasi QR Code ruangan.';
      return null;
    }
  }

  Future<Facility?> scanQr(String qrCode) async {
    _errorMessage = null;
    try {
      return await _facilityService.scanQr(qrCode);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal memvalidasi QR Code.';
      return null;
    }
  }

  Future<void> fetchAll({String? search}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _facilityService.getRooms(),
        _facilityService.getFacilities(search: search),
      ]);
      _rooms = results[0] as List<Room>;
      _facilities = results[1] as List<Facility>;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat data fasilitas dan ruangan.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Room?> saveRoom({
    int? id,
    required String floor,
    required String roomNumber,
    required String name,
    String? qrCode,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final Room savedRoom;
      if (id == null) {
        savedRoom = await _facilityService.createRoom(
          floor: floor,
          roomNumber: roomNumber,
          name: name,
          qrCode: qrCode,
        );
        _rooms = [..._rooms, savedRoom];
      } else {
        savedRoom = await _facilityService.updateRoom(
          id: id,
          floor: floor,
          roomNumber: roomNumber,
          name: name,
          qrCode: qrCode,
        );
        _rooms = _rooms.map((r) => r.id == savedRoom.id ? savedRoom : r).toList();
      }
      return savedRoom;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan ruangan.';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteRoom(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _facilityService.deleteRoom(id);
      await fetchAll();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menghapus ruangan.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> saveFacility({
    int? id,
    required int roomId,
    required String name,
    String? category,
    String? qrCode,
    String status = 'active',
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (id == null) {
        await _facilityService.createFacility(
          roomId: roomId,
          name: name,
          category: category,
          qrCode: qrCode,
          status: status,
        );
      } else {
        await _facilityService.updateFacility(
          id: id,
          roomId: roomId,
          name: name,
          category: category,
          qrCode: qrCode,
          status: status,
        );
      }
      await fetchAll();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan fasilitas.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteFacility(int id) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _facilityService.deleteFacility(id);
      await fetchAll();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menghapus fasilitas.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clear() {
    _rooms = [];
    _facilities = [];
    _errorMessage = null;
    notifyListeners();
  }
}
