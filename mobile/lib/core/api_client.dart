import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, dynamic>? errors;

  const ApiException({
    required this.statusCode,
    required this.message,
    this.errors,
  });

  @override
  String toString() => message;
}

class ApiClient {
  final http.Client _client;
  String? _token;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  String? get token => _token;

  void setToken(String? token) {
    _token = (token != null && token.isNotEmpty) ? token : null;
  }

  Map<String, String> _headers({bool includeJsonContentType = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (includeJsonContentType) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Uri _buildUri(String path, [Map<String, String>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('${ApiConfig.baseUrl}$cleanPath');
    if (queryParams == null || queryParams.isEmpty) return uri;
    final filtered = Map<String, String>.fromEntries(
      queryParams.entries.where((e) => e.value.isNotEmpty),
    );
    return uri.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    try {
      final response = await _client
          .get(_buildUri(path, queryParams), headers: _headers(includeJsonContentType: false))
          .timeout(const Duration(seconds: 20));
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Permintaan ke server timeout. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _client
          .post(
            _buildUri(path),
            headers: _headers(),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 20));
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Permintaan ke server timeout. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _client
          .put(
            _buildUri(path),
            headers: _headers(),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 20));
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Permintaan ke server timeout. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final response = await _client
          .delete(_buildUri(path), headers: _headers(includeJsonContentType: false))
          .timeout(const Duration(seconds: 20));
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Permintaan ke server timeout. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    }
  }

  Future<Map<String, dynamic>> multipartPost(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _buildUri(path));
      request.headers.addAll(_headers(includeJsonContentType: false));
      request.fields.addAll(fields);
      request.files.add(
        http.MultipartFile.fromBytes(fileField, bytes, filename: filename),
      );

      final streamed = await _client.send(request).timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      return _decodeResponse(response);
    } on TimeoutException {
      throw const ApiException(
        statusCode: 408,
        message: 'Upload foto timeout. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw const ApiException(
        statusCode: 0,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi jaringan Anda.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {
        decoded = {};
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    String message = (decoded['message'] ?? '').toString();
    final errors = decoded['errors'] is Map<String, dynamic>
        ? decoded['errors'] as Map<String, dynamic>
        : null;

    if (errors != null && errors.isNotEmpty) {
      final firstVal = errors.values.first;
      if (firstVal is List && firstVal.isNotEmpty) {
        message = firstVal.first.toString();
      }
    }

    if (message.isEmpty) {
      message = 'Terjadi kesalahan server (${response.statusCode}).';
    }

    throw ApiException(
      statusCode: response.statusCode,
      message: message,
      errors: errors,
    );
  }
}
