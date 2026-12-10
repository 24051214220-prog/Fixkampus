import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  static const String _tokenKey = 'fixkampus_auth_token';
  static const String _userKey = 'fixkampus_auth_user';

  final ApiClient apiClient;
  late final AuthService _authService;

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  AuthProvider(this.apiClient) {
    _authService = AuthService(apiClient);
  }

  User? get user => _user;
  bool get isAuthenticated => _user != null && apiClient.token != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<User?> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString(_tokenKey);
    if (savedToken == null || savedToken.isEmpty) {
      await _clearSession(prefs);
      return null;
    }

    apiClient.setToken(savedToken);
    try {
      final me = await _authService.me();
      _user = me;
      await prefs.setString(_userKey, jsonEncode(me.toJson()));
      notifyListeners();
      return me;
    } catch (_) {
      await _clearSession(prefs);
      notifyListeners();
      return null;
    }
  }

  Future<User?> login({
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.login(
        username: username,
        password: password,
      );
      apiClient.setToken(result.token);
      _user = result.user;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.token);
      await prefs.setString(_userKey, jsonEncode(result.user.toJson()));

      _isLoading = false;
      notifyListeners();
      return result.user;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Gagal masuk. Silakan coba lagi.';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<User?> register({
    required String name,
    required String username,
    required String password,
    required String passwordConfirmation,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.register(
        name: name,
        username: username,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      apiClient.setToken(result.token);
      _user = result.user;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, result.token);
      await prefs.setString(_userKey, jsonEncode(result.user.toJson()));

      _isLoading = false;
      notifyListeners();
      return result.user;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (_) {
      _errorMessage = 'Gagal mendaftar. Silakan coba lagi.';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> uploadAvatar({
    required Uint8List bytes,
    String filename = 'avatar.png',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updatedUser = await _authService.uploadAvatar(
        bytes: bytes,
        filename: filename,
      );
      _user = updatedUser;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_userKey, jsonEncode(updatedUser.toJson()));
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mengunggah foto profil.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _authService.logout();
    } catch (_) {
      // Clear local session regardless of network failure
    }
    final prefs = await SharedPreferences.getInstance();
    await _clearSession(prefs);
    notifyListeners();
  }

  Future<void> _clearSession(SharedPreferences prefs) async {
    apiClient.setToken(null);
    _user = null;
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }
}
