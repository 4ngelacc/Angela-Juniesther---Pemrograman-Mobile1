import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'claim_service.dart';
import 'reward_service.dart';

/// Id avatar bawaan aplikasi yang dipakai user baru.
const String kDefaultAvatarId = 'girl_yellow';

/// Data user yang tersimpan (sementara di memori).
///
/// [name], [email], [avatarId] dan [photoBytes] bisa diubah lewat halaman
/// Ubah Profil (pakai `AuthService.updateProfile`). Objek yang sama dipakai
/// semua halaman, jadi perubahan langsung terlihat di mana-mana.
class AppUser {
  AppUser({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    this.avatarId = kDefaultAvatarId,
    this.photoBytes,
  });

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

/// Penyimpanan user sederhana di memori.
/// Data hilang saat aplikasi ditutup. Ganti dengan API / database bila perlu.
class AuthService extends ChangeNotifier {
  AuthService._();

  static final AuthService instance = AuthService._();

  final List<AppUser> _users = [];

  bool emailExists(String email) {
    final e = email.trim().toLowerCase();
    return _users.any((u) => u.email.toLowerCase() == e);
  }

  void register(AppUser user) => _users.add(user);

  /// Login dengan email atau username (nama lengkap) + password.
  /// Mengembalikan `null` jika data tidak ada / salah.
  AppUser? login(String identifier, String password) {
    final id = identifier.trim().toLowerCase();
    if (id.isEmpty || password.isEmpty) return null;
    for (final u in _users) {
      final match = u.email.toLowerCase() == id || u.name.toLowerCase() == id;
      if (match && u.password == password) return u;
    }
    return null;
  }

  /// Simpan perubahan dari halaman Ubah Profil.
  /// Mengembalikan pesan error (mis. email sudah dipakai), atau `null` jika
  /// berhasil. Poin, klaim & voucher ikut pindah kalau email diganti.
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
