import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'auth_service.dart';

/// Jarak waktu antar klaim di satu merchant (syarat "1 klaim per pengguna
/// setiap 4 jam").
const Duration kClaimCooldown = Duration(hours: 4);

/// Jam buka satu hari / rentang hari, mis. "Senin - Jumat 07.00 - 22.00".
class OpenHours {
  const OpenHours(this.label, this.open, this.close);

  final String label;

  /// Jam buka & tutup (0-24).
  final int open;
  final int close;

  String get range => '${_hh(open)}.00 - ${_hh(close)}.00';
}

String _hh(int h) => h.toString().padLeft(2, '0');

/// Jam operasional umum (dipakai bila merchant tidak punya jam sendiri).
const List<OpenHours> kDefaultHours = [
  OpenHours('Senin - Jumat', 7, 22),
  OpenHours('Sabtu', 8, 23),
  OpenHours('Minggu', 8, 21),
];

const List<String> kDefaultTerms = [
  'Wajib membawa wadah sendiri saat memesan',
  'Scan QR di meja kasir setelah transaksi',
  '1 klaim per pengguna setiap 4 jam',
  'Tidak berlaku untuk menu paket promo',
];

/// Data merchant. Juga berfungsi sebagai "database barcode":
/// hanya QR / kode yang terdaftar di sini yang bisa diklaim.
class Merchant {
  const Merchant(
    this.code,
    this.name, {
    this.category = 'Kafe',
    this.points = 25,
    this.distanceKm = 0.4,
    this.address = 'Jl. Raya Sidoarjo No. 12, Sidoarjo',
    this.promoLabel = 'PROMO WADAH SENDIRI',
    this.promoTitle = 'Diskon 15%',
    this.promoDesc = 'Berlaku tiap bawa tumbler / wadah sendiri',
    this.hours = kDefaultHours,
    this.terms = kDefaultTerms,
  });

  /// Isi QR Code kasir (juga kode yang tertera di bawah QR).
  final String code;
  final String name;

  /// Kategori (Kafe, Toko Roti, dst) & jarak (km) untuk subjudul detail.
  final String category;
  final double distanceKm;

  /// Poin yang didapat tiap klaim berhasil di merchant ini.
  final int points;

  final String address;
  final String promoLabel;
  final String promoTitle;
  final String promoDesc;
  final List<OpenHours> hours;
  final List<String> terms;

  String get distanceText => '${distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km';

  /// Jam operasional untuk hari pada [t].
  OpenHours hoursFor(DateTime t) {
    if (t.weekday == DateTime.saturday) return hours[1];
    if (t.weekday == DateTime.sunday) return hours[2];
    return hours[0];
  }

  bool isOpenAt(DateTime t) {
    final h = hoursFor(t);
    final now = t.hour + t.minute / 60;
    return now >= h.open && now < h.close;
  }
}

class MerchantService {
  MerchantService._();

  /// TAMBAH merchant / barcode baru di sini.
  /// Isi QR Code harus SAMA PERSIS dengan kode di bawah.
  /// Urutan di sini = urutan di halaman Merchant.
  static const List<Merchant> merchants = [
    Merchant('KS-2047-AB', 'Kopi Kenangan'),
    Merchant(
      'RO-3318-GH',
      "Roti'O",
      category: 'Toko Roti',
      points: 10,
      distanceKm: 0.9,
      address: 'Jl. Gajah Mada No. 5, Sidoarjo',
      promoTitle: 'Diskon 10%',
      promoDesc: 'Berlaku tiap bawa kotak makan / wadah sendiri',
    ),
    Merchant(
      'FR-1031-CD',
      'Fore',
      distanceKm: 1.2,
      address: 'Jl. Pahlawan No. 21, Sidoarjo',
    ),
    Merchant(
      'JJ-5520-EF',
      'Janji Jiwa',
      distanceKm: 1.8,
      address: 'Jl. Diponegoro No. 8, Sidoarjo',
    ),
  ];

  /// Cari merchant dari isi QR / kode manual.
  /// Tidak peka huruf besar-kecil, tapi isinya harus sama persis.
  /// Mengembalikan null bila barcode tidak terdaftar.
  static Merchant? lookup(String raw) {
    final text = raw.trim().toUpperCase();
    if (text.isEmpty) return null;
    for (final m in merchants) {
      if (text == m.code.toUpperCase()) return m;
    }
    return null;
  }

  /// Cari merchant dari nama (mis. nama outlet pada aktivitas klaim).
  static Merchant? byName(String name) {
    for (final m in merchants) {
      if (m.name == name) return m;
    }
    return null;
  }
}

/// Merchant favorit per akun (sementara di memori).
class FavoriteMerchants extends ChangeNotifier {
  FavoriteMerchants._();

  static final FavoriteMerchants instance = FavoriteMerchants._();

  // Dikaitkan ke objek user (bukan email), jadi tetap aman kalau email diganti.
  final Expando<Set<String>> _byUser = Expando<Set<String>>('favorites');

  Set<String> _of(AppUser u) {
    var set = _byUser[u];
    if (set == null) {
      set = <String>{};
      _byUser[u] = set;
    }
    return set;
  }

  bool isFavorite(AppUser u, Merchant m) => _of(u).contains(m.code);

  /// Mengembalikan `true` bila sekarang menjadi favorit.
  bool toggle(AppUser u, Merchant m) {
    final set = _of(u);
    final added = set.add(m.code);
    if (!added) set.remove(m.code);
    notifyListeners();
    return added;
  }
}
