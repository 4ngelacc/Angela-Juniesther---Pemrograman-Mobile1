import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Kalau pakai HP asli, isi dengan alamat laptop kamu di Wi-Fi yang sama,
/// contoh: 'http://192.168.1.10:8000/api'. Kosongkan untuk pengaturan otomatis.
const String kApiBaseUrlOverride = '';

/// Alamat server Laravel.
///  - Chrome / Windows : 127.0.0.1
///  - Emulator Android : 10.0.2.2 (alamat laptop dilihat dari emulator)
String get apiBaseUrl {
  if (kApiBaseUrlOverride.isNotEmpty) return kApiBaseUrlOverride;
  if (kIsWeb) return 'http://127.0.0.1:8000/api';
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000/api';
  }
  return 'http://127.0.0.1:8000/api';
}

/// Hasil panggilan API. Tidak pernah melempar error: kalau server tidak
/// terjangkau, [networkError] bernilai true.
class ApiResponse {
  const ApiResponse({
    required this.status,
    required this.success,
    required this.message,
    this.data,
    this.errors = const {},
    this.networkError = false,
  });

  final int status;
  final bool success;
  final String message;
  final dynamic data;
  final Map<String, dynamic> errors;
  final bool networkError;

  Map<String, dynamic> get dataMap =>
      data is Map<String, dynamic> ? data as Map<String, dynamic> : const {};

  /// Pesan error pertama untuk satu field (mis. 'email'), atau null.
  String? fieldError(String field) {
    final v = errors[field];
    if (v is List && v.isNotEmpty) return v.first.toString();
    if (v is String) return v;
    return null;
  }
}

/// Pembungkus http: menambah header, token login, dan membaca format
/// `{ success, message, data, errors }` dari Laravel.
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  /// Token login (Sanctum). Disimpan di memori, hilang saat app ditutup.
  String? token;

  static const Duration _timeout = Duration(seconds: 15);

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path) => Uri.parse('$apiBaseUrl$path');

  Future<ApiResponse> get(String path) =>
      _send(() => http.get(_uri(path), headers: _headers));

  Future<ApiResponse> post(String path, {Map<String, dynamic>? body}) => _send(
        () => http.post(
          _uri(path),
          headers: _headers,
          body: jsonEncode(body ?? {}),
        ),
      );

  Future<ApiResponse> _send(Future<http.Response> Function() request) async {
    try {
      final res = await request().timeout(_timeout);
      return _parse(res);
    } on TimeoutException {
      return _networkError('Server tidak merespons. Coba lagi sebentar.');
    } catch (e) {
      debugPrint('API error ($apiBaseUrl): $e');
      return _networkError(
        'Tidak bisa terhubung ke server. Pastikan server Laravel sudah berjalan.',
      );
    }
  }

  ApiResponse _parse(http.Response res) {
    dynamic json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      json = null;
    }

    if (json is Map<String, dynamic>) {
      final errors = json['errors'];
      return ApiResponse(
        status: res.statusCode,
        success: json['success'] == true,
        message: (json['message'] ?? '').toString(),
        data: json['data'],
        errors: errors is Map ? Map<String, dynamic>.from(errors) : const {},
      );
    }

    return ApiResponse(
      status: res.statusCode,
      success: false,
      message: 'Server error (${res.statusCode})',
    );
  }

  ApiResponse _networkError(String message) => ApiResponse(
        status: 0,
        success: false,
        message: message,
        networkError: true,
      );
}
