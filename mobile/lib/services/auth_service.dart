import 'dart:typed_data';

import '../core/api_client.dart';
import '../models/user.dart';

class LoginResult {
  final String token;
  final User user;

  const LoginResult({required this.token, required this.user});
}

class AuthService {
  final ApiClient _client;

  AuthService(this._client);

  Future<LoginResult> login({
    required String username,
    required String password,
  }) async {
    final json = await _client.post('/login', body: {
      'username': username.trim(),
      'password': password,
    });

    final token = (json['token'] ?? '').toString();
    final userMap = json['user'] as Map<String, dynamic>? ?? {};
    return LoginResult(token: token, user: User.fromJson(userMap));
  }

  Future<LoginResult> register({
    required String name,
    required String username,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await _client.post('/register', body: {
      'name': name.trim(),
      'username': username.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
    });

    final token = (json['token'] ?? '').toString();
    final userMap = json['user'] as Map<String, dynamic>? ?? {};
    return LoginResult(token: token, user: User.fromJson(userMap));
  }

  Future<User> me() async {
    final json = await _client.get('/me');
    final userMap = json['user'] as Map<String, dynamic>? ?? {};
    return User.fromJson(userMap);
  }

  Future<User> uploadAvatar({
    required Uint8List bytes,
    String filename = 'avatar.png',
  }) async {
    final json = await _client.multipartPost(
      '/profile/avatar',
      fields: const {},
      fileField: 'avatar',
      bytes: bytes,
      filename: filename,
    );
    final userMap = json['user'] as Map<String, dynamic>? ?? {};
    return User.fromJson(userMap);
  }

  Future<void> logout() async {
    await _client.post('/logout');
  }
}
