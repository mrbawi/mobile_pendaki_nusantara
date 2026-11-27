import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/api_constants.dart';
import '../models/api_response.dart';

/// Satu-satunya tempat komunikasi HTTP ke API Laravel.
///
/// Gunakan [dataParser] untuk response `data` yang berupa single object.
/// Gunakan [listParser] untuk response `data` yang berupa JSON array —
/// listParser menerima `dynamic` dan mengembalikan `dynamic` (biasanya List),
/// lalu hasilnya di-cast ke T di [ApiResponse.fromJson].
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const Duration _timeout = Duration(seconds: 15);

  /// Dipanggil saat token 401 pada endpoint terproteksi.
  void Function()? onUnauthorized;

  String? _cachedToken;

  Future<String?> _getToken() async {
    if (_cachedToken != null) return _cachedToken;
    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(ApiConstants.tokenKey);
    return _cachedToken;
  }

  /// Publik: digunakan AuthProvider saat tryAutoLogin.
  Future<String?> readSavedToken() => _getToken();

  Future<void> saveToken(String token) async {
    _cachedToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ApiConstants.tokenKey, token);
  }

  Future<void> clearToken() async {
    _cachedToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(ApiConstants.tokenKey);
  }

  Map<String, String> _headers(String? token) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  // ---------------------------------------------------------------------------
  // Public HTTP methods
  // ---------------------------------------------------------------------------

  Future<ApiResponse<T>> get<T>(
    String url, {
    Map<String, String>? query,
    T Function(dynamic)? dataParser,
  }) =>
      _send<T>('GET', url, query: query, dataParser: dataParser);

  Future<ApiResponse<T>> post<T>(
    String url, {
    Object? body,
    Map<String, String>? query,
    T Function(dynamic)? dataParser,
  }) =>
      _send<T>('POST', url, body: body, query: query, dataParser: dataParser);

  Future<ApiResponse<T>> put<T>(
    String url, {
    Object? body,
    Map<String, String>? query,
    T Function(dynamic)? dataParser,
  }) =>
      _send<T>('PUT', url, body: body, query: query, dataParser: dataParser);

  Future<ApiResponse<T>> delete<T>(
    String url, {
    Object? body,
    Map<String, String>? query,
    T Function(dynamic)? dataParser,
  }) =>
      _send<T>('DELETE', url, body: body, query: query, dataParser: dataParser);

  Future<ApiResponse<T>> postMultipart<T>(
    String url, {
    required Map<String, String> fields,
    Uint8List? fileBytes,
    String? fileName,
    String fileField = 'image',
    Map<String, String>? query,
    T Function(dynamic)? dataParser,
  }) async {
    final token = await _getToken();
    final uri = _buildUri(url, query);

    try {
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll({
          'Accept': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        })
        ..fields.addAll(fields);

      if (fileBytes != null && fileName != null) {
        request.files.add(http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: fileName,
        ));
      }

      final streamedResponse = await request.send().timeout(_timeout);
      final response =
          await http.Response.fromStream(streamedResponse).timeout(_timeout);

      return _parseResponse<T>(
        url: url,
        statusCode: response.statusCode,
        body: response.body,
        dataParser: dataParser,
      );
    } on SocketException {
      return _failure('Tidak bisa terhubung ke server');
    } on TimeoutException {
      return _failure('Tidak bisa terhubung ke server');
    } on HttpException {
      return _failure('Tidak bisa terhubung ke server');
    } catch (_) {
      return _failure('Terjadi kesalahan tidak terduga');
    }
  }

  // ---------------------------------------------------------------------------
  // Core
  // ---------------------------------------------------------------------------

  Future<ApiResponse<T>> _send<T>(
    String method,
    String url, {
    Object? body,
    Map<String, String>? query,
    T Function(dynamic)? dataParser,
  }) async {
    final token = await _getToken();
    final uri = _buildUri(url, query);
    final encodedBody = body != null ? jsonEncode(body) : null;

    try {
      final http.Response response;
      final headers = _headers(token);

      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers).timeout(_timeout);
          break;
        case 'POST':
          response = await http
              .post(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
          break;
        case 'PUT':
          response = await http
              .put(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
          break;
        case 'DELETE':
          response = await http
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(_timeout);
          break;
        default:
          return _failure('Metode HTTP tidak dikenal');
      }

      return _parseResponse<T>(
        url: url,
        statusCode: response.statusCode,
        body: response.body,
        dataParser: dataParser,
      );
    } on SocketException {
      return _failure('Tidak bisa terhubung ke server');
    } on TimeoutException {
      return _failure('Tidak bisa terhubung ke server');
    } on HttpException {
      return _failure('Tidak bisa terhubung ke server');
    } catch (_) {
      return _failure('Terjadi kesalahan tidak terduga');
    }
  }

  ApiResponse<T> _parseResponse<T>({
    required String url,
    required int statusCode,
    required String body,
    T Function(dynamic)? dataParser,
  }) {
    Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(body);
      json = decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      json = {};
    }

    if (statusCode == 401 && _isProtectedEndpoint(url)) {
      clearToken();
      onUnauthorized?.call();
    }

    return ApiResponse.fromJson(json,
        statusCode: statusCode, dataParser: dataParser);
  }

  static bool _isProtectedEndpoint(String url) =>
      !url.contains('/login') && !url.contains('/register');

  static Uri _buildUri(String url, Map<String, String>? query) {
    final base = Uri.parse(url);
    if (query == null || query.isEmpty) return base;
    return base.replace(queryParameters: {...base.queryParameters, ...query});
  }

  static ApiResponse<T> _failure<T>(String message) =>
      ApiResponse<T>(statusCode: 0, success: false, message: message);
}
