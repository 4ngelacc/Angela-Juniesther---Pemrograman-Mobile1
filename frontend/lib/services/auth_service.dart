import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../core/api_client.dart';
import 'claim_service.dart';
import 'reward_service.dart';

/// Id avatar bawaan aplikasi yang dipakai user baru.
const String kDefaultAvatarId = 'girl_yellow';

/// Data user yang sedang login.
///
/// [name], [email], [avatarId] dan [photoBytes] bisa diubah lewat halaman
/// Ubah Profil (pakai `AuthService.updateProfile`). Objek yang sama dipakai
/// semua halaman, jadi perubahan langsung terlihat di mana-mana.
class AppUser {
  AppUser({
    required this.name,
    required this.email,
    required this.phone,
    this.password = '',
    this.avatarId = kDefaultAvatarId,
    this.photoBytes,
  });

  /// Dari data `user` di response API. Password tidak pernah dikirim server.
  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        name: (json['name'] ?? '').toString(),
        email: (json['email'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        avatarId: (json['avatar_id'] ?? kDefaultAvatarId).toString(),
      );

  String name;
  String email;
  final String phone;
  final String password;

  /// Avatar bawaan aplikasi yang dipilih (lihat `kAvatarOptions`).
  String avatarId;

  /// Foto dari galeri. Kalau tidak null, foto ini yang ditampilkan.
  Uint8List? photoBytes;

  /// Nama depan, dipakai untuk sapaan.
  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.first;
  }
}

/// Hasil register / login.
class AuthResult {
  const AuthResult({
    this.user,
    this.message = '',
    this.fieldErrors = const {},
    this.networkError = false,
  });

  /// Tidak null kalau berhasil.
  final AppUser? user;

  /// Pesan dari server (atau pesan koneksi kalau [networkError]).
  final String message;

  /// Error per field dari server, mis. {'email': 'Email sudah terdaftar'}.
  final Map<String, String> fieldErrors;

  /// true kalau server tidak bisa dihubungi.
  final bool networkError;

  bool get ok => user != null;
}

/// Register, login, dan logout lewat API Laravel (`/api/auth/...`).
class AuthService extends ChangeNotifier {
  AuthService._();

  static final AuthService instance = AuthService._();

  // Daftar user yang sedang dikenal app. Masih dipakai `updateProfile` di bawah
  // (sementara, sampai Ubah Profil juga disambung ke API).
  final List<AppUser> _users = [];

  void _remember(AppUser user) {
    _users.removeWhere(
      (u) => u.email.toLowerCase() == user.email.toLowerCase(),
    );
    _users.add(user);
  }

  /// Daftar akun baru. User baru otomatis login (token disimpan).
  Future<AuthResult> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final res = await ApiClient.instance.post('/auth/register', body: {
      'name': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'password': password,
      'password_confirmation': password,
    });
    return _handleAuth(res);
  }

  /// Login dengan email atau username (nama lengkap) + password.
  Future<AuthResult> login(String identifier, String password) async {
    final res = await ApiClient.instance.post('/auth/login', body: {
      'identifier': identifier.trim(),
      'password': password,
    });
    return _handleAuth(res);
  }

  /// Keluar: hapus token di server dan di app.
  Future<void> logout() async {
    await ApiClient.instance.post('/auth/logout');
    ApiClient.instance.token = null;
  }

  AuthResult _handleAuth(ApiResponse res) {
    if (res.networkError) {
      return AuthResult(message: res.message, networkError: true);
    }

    if (!res.success) {
      final fieldErrors = <String, String>{};
      for (final key in res.errors.keys) {
        if (key == 'code') continue;
        final msg = res.fieldError(key);
        if (msg != null) fieldErrors[key] = msg;
      }
      return AuthResult(message: res.message, fieldErrors: fieldErrors);
    }

    final data = res.dataMap;
    final userJson = data['user'];
    final token = data['token'];
    if (userJson is! Map<String, dynamic> || token is! String) {
      return const AuthResult(message: 'Respons server tidak dikenali');
    }

    ApiClient.instance.token = token;
    final user = AppUser.fromJson(userJson);
    _remember(user);
    return AuthResult(user: user);
  }

  /// Simpan perubahan dari halaman Ubah Profil.
  /// Mengembalikan pesan error (mis. email sudah dipakai), atau `null` jika
  /// berhasil. Poin, klaim & voucher ikut pindah kalau email diganti.
  ///
  /// CATATAN: bagian ini masih lokal (belum ke API). Disambung di langkah
  /// berikutnya (profil).
  String? updateProfile(
    AppUser user, {
    required String name,
    required String email,
    required String avatarId,
    Uint8List? photoBytes,
  }) {
    final newEmail = email.trim();
    final key = newEmail.toLowerCase();
    final taken = _users.any(
      (u) => !identical(u, user) && u.email.toLowerCase() == key,
    );
    if (taken) return 'Email sudah terdaftar';

    final oldEmail = user.email;
    user
      ..name = name.trim()
      ..email = newEmail
      ..avatarId = avatarId
      ..photoBytes = photoBytes;

    if (oldEmail.toLowerCase() != key) {
      ClaimService.instance.moveUser(oldEmail, newEmail);
      RewardService.instance.moveUser(oldEmail, newEmail);
    }
    notifyListeners();
    return null;
  }
}
