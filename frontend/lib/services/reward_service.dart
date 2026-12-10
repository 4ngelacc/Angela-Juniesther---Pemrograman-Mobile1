import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'auth_service.dart';
import 'claim_service.dart';

/// Jenis reward. Dipakai untuk ikon dan filter di Katalog Reward.
enum RewardType { discount, free, voucher }

const List<String> _monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// 1250 -> "1.250"
String formatPoints(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return negative ? '-$buf' : buf.toString();
}

/// "15 Des 2026"
String formatDateLong(DateTime d) =>
    '${d.day} ${_monthShort[d.month - 1]} ${d.year}';

/// "s.d. 31 Des"
String formatValidUntilShort(DateTime d) =>
    's.d. ${d.day} ${_monthShort[d.month - 1]}';

/// Satu reward di katalog (bisa ditukar dengan poin).
class Reward {
  const Reward({
    required this.id,
    required this.type,
    required this.title,
    required this.outlet,
    required this.cost,
    required this.ticketLabel,
    required this.ticketValue,
    required this.ticketTitle,
    required this.detailTitle,
    required this.description,
    required this.offerUntil,
    required this.voucherUntil,
  });

  /// Diskon persen, mis. "Diskon 20% Semua Minuman".
  factory Reward.discount({
    required int id,
    required String outlet,
    required int percent,
    required int cost,
    String scope = 'semua minuman',
  }) {
    final cap = scope[0].toUpperCase() +
        scope.substring(1).replaceAllMapped(
            RegExp(r' (\w)'), (m) => ' ${m[1]!.toUpperCase()}');
    return Reward(
      id: id,
      type: RewardType.discount,
      title: 'Diskon $percent%',
      outlet: outlet,
      cost: cost,
      ticketLabel: 'Diskon',
      ticketValue: '$percent%',
      ticketTitle: 'Diskon $percent% $scope',
      detailTitle: 'Diskon $percent% $cap',
      description: 'Nikmati diskon $percent% untuk $scope reguler. '
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      offerUntil: _kOfferUntil,
      voucherUntil: _kVoucherUntil,
    );
  }

  /// Voucher nominal rupiah, mis. "Voucher 25rb".
  factory Reward.nominal({
    required int id,
    required String outlet,
    required int thousand,
    required int cost,
  }) {
    return Reward(
      id: id,
      type: RewardType.voucher,
      title: 'Voucher ${thousand}rb',
      outlet: outlet,
      cost: cost,
      ticketLabel: 'Voucher',
      ticketValue: 'Rp${thousand}rb',
      ticketTitle: 'Voucher Rp $thousand.000',
      detailTitle: 'Voucher Belanja Rp$thousand.000',
      description: 'Gunakan voucher senilai Rp$thousand.000 untuk pembelian '
          'di outlet $outlet. Tunjukkan kode voucher ke kasir sebelum '
          'membayar.',
      offerUntil: _kOfferUntil,
      voucherUntil: _kVoucherUntil,
    );
  }

  /// Reward gratis (B1G1, gratis topping, dst).
  factory Reward.free({
    required int id,
    required String outlet,
    required String title,
    required String ticketValue,
    required String detailTitle,
    required String description,
    required int cost,
  }) {
    return Reward(
      id: id,
      type: RewardType.free,
      title: title,
      outlet: outlet,
      cost: cost,
      ticketLabel: 'Gratis',
      ticketValue: ticketValue,
      ticketTitle: detailTitle,
      detailTitle: detailTitle,
      description: description,
      offerUntil: _kOfferUntil,
      voucherUntil: _kVoucherUntil,
    );
  }

  final int id;
  final RewardType type;

  /// Judul singkat di kartu, mis. "Diskon 15%".
  final String title;
  final String outlet;
  final int cost;

  /// Tulisan kecil di voucher ("Diskon") dan nilai besarnya ("20%").
  final String ticketLabel;
  final String ticketValue;

  /// Judul di kartu halaman detail, mis. "Diskon 20% semua minuman".
  final String ticketTitle;

  /// Judul besar di halaman detail, mis. "Diskon 20% Semua Minuman".
  final String detailTitle;
  final String description;

  /// "Berlaku s.d." di halaman detail.
  final DateTime offerUntil;

  /// Masa berlaku voucher setelah ditukar ("s.d. 31 Des").
  final DateTime voucherUntil;

  List<String> get terms => [
        'Tidak dapat digabung promo lain',
        'Sekali pakai per kode',
        'Berlaku di outlet $outlet',
      ];
}

final DateTime _kOfferUntil = DateTime(2026, 12, 15);
final DateTime _kVoucherUntil = DateTime(2026, 12, 31);

/// Voucher yang sudah dibeli user. Aktif = belum dipakai di outlet.
class UserVoucher {
  UserVoucher({
    required this.code,
    required this.reward,
    required this.boughtAt,
    this.used = false,
    this.usedAt,
  });

  final String code;
  final Reward reward;
  final DateTime boughtAt;

  /// `true` setelah voucher dipakai di outlet (masuk tab "Terpakai").
  bool used;

  /// Waktu voucher dipakai (null kalau belum dipakai).
  DateTime? usedAt;
}

/// Katalog reward + voucher milik user (sementara di memori, per akun).
/// Nanti ganti isi katalog / `purchase` dengan data dari API / database.
class RewardService extends ChangeNotifier {
  RewardService._();

  static final RewardService instance = RewardService._();

  /// Katalog (urutan pertama mengikuti desain).
  final List<Reward> catalog = [
    Reward.discount(id: 1, outlet: 'Fore', percent: 15, cost: 300),
    Reward.nominal(id: 2, outlet: "Roti'O", thousand: 25, cost: 400),
    Reward.free(
      id: 3,
      outlet: 'Tea Break',
      title: 'B1G1',
      ticketValue: 'B1G1',
      detailTitle: 'Beli 1 Gratis 1 Semua Minuman',
      description: 'Beli 1 minuman apa saja dan dapatkan 1 minuman gratis. '
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 650,
    ),
    Reward.discount(id: 4, outlet: 'Kopi Kenangan', percent: 15, cost: 270),
    Reward.discount(id: 5, outlet: 'Kopi Kenangan', percent: 20, cost: 500),
    Reward.discount(id: 6, outlet: 'Janji Jiwa', percent: 10, cost: 200),
    Reward.discount(id: 7, outlet: 'Fore', percent: 25, cost: 550),
    Reward.nominal(id: 8, outlet: 'Kopi Kenangan', thousand: 10, cost: 180),
    Reward.nominal(id: 9, outlet: 'Janji Jiwa', thousand: 15, cost: 250),
    Reward.nominal(id: 10, outlet: 'Fore', thousand: 50, cost: 800),
    Reward.nominal(id: 11, outlet: 'Tea Break', thousand: 20, cost: 320),
    Reward.nominal(id: 12, outlet: 'Kopi Kenangan', thousand: 25, cost: 420),
    Reward.free(
      id: 13,
      outlet: 'Kopi Kenangan',
      title: 'B1G1',
      ticketValue: 'B1G1',
      detailTitle: 'Beli 1 Gratis 1 Semua Minuman',
      description: 'Beli 1 minuman apa saja dan dapatkan 1 minuman gratis. '
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 600,
    ),
    Reward.free(
      id: 14,
      outlet: 'Fore',
      title: 'B1G1',
      ticketValue: 'B1G1',
      detailTitle: 'Beli 1 Gratis 1 Semua Minuman',
      description: 'Beli 1 minuman apa saja dan dapatkan 1 minuman gratis. '
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 700,
    ),
    Reward.free(
      id: 15,
      outlet: 'Janji Jiwa',
      title: 'Gratis 1 Minuman',
      ticketValue: 'Gratis',
      detailTitle: 'Gratis 1 Minuman Reguler',
      description: 'Dapatkan 1 minuman reguler gratis pilihan kamu. '
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 450,
    ),
    Reward.free(
      id: 16,
      outlet: 'Tea Break',
      title: 'Gratis Topping',
      ticketValue: 'Gratis',
      detailTitle: 'Gratis Topping Pilihan',
      description: 'Dapatkan 1 topping gratis untuk setiap minuman kamu. '
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 120,
    ),
    Reward.free(
      id: 17,
      outlet: "Roti'O",
      title: 'Gratis Roti',
      ticketValue: 'Gratis',
      detailTitle: "Gratis 1 Roti'O Original",
      description: "Dapatkan 1 Roti'O Original gratis. "
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 350,
    ),
    Reward.discount(id: 18, outlet: 'Janji Jiwa', percent: 30, cost: 900),
    Reward.discount(
        id: 19, outlet: "Roti'O", percent: 10, cost: 150, scope: 'semua produk'),
    Reward.discount(id: 20, outlet: 'Tea Break', percent: 20, cost: 380),
    Reward.nominal(id: 21, outlet: 'Kopi Kenangan', thousand: 100, cost: 1500),
    Reward.free(
      id: 22,
      outlet: 'Janji Jiwa',
      title: 'B1G1',
      ticketValue: 'B1G1',
      detailTitle: 'Beli 1 Gratis 1 Semua Minuman',
      description: 'Beli 1 minuman apa saja dan dapatkan 1 minuman gratis. '
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 620,
    ),
    Reward.free(
      id: 23,
      outlet: 'Fore',
      title: 'Gratis Upsize',
      ticketValue: 'Gratis',
      detailTitle: 'Gratis Upsize Semua Minuman',
      description: 'Upsize minuman kamu ke ukuran lebih besar tanpa biaya '
          'tambahan. Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 100,
    ),
    Reward.free(
      id: 24,
      outlet: "Roti'O",
      title: 'Gratis 1 Roti',
      ticketValue: 'Gratis',
      detailTitle: 'Gratis 1 Roti Pilihan',
      description: 'Dapatkan 1 roti pilihan gratis. '
          'Tunjukkan kode voucher ke kasir sebelum membayar.',
      cost: 280,
    ),
  ];

  final Map<String, List<UserVoucher>> _byUser = {};

  List<UserVoucher> _list(AppUser u) =>
      _byUser.putIfAbsent(u.email.toLowerCase(), () => []);

  /// Voucher yang belum dipakai di outlet (terbaru di depan).
  List<UserVoucher> activeVouchersOf(AppUser u) =>
      _list(u).where((v) => !v.used).toList().reversed.toList();

  int activeCountOf(AppUser u) => _list(u).where((v) => !v.used).length;

  /// Voucher yang sudah dipakai di outlet (yang terakhir dipakai di depan).
  List<UserVoucher> usedVouchersOf(AppUser u) {
    final list = _list(u).where((v) => v.used).toList();
    list.sort((a, b) => (b.usedAt ?? b.boughtAt).compareTo(a.usedAt ?? a.boughtAt));
    return list;
  }

  /// Tandai voucher sudah dipakai: pindah dari tab "Aktif" ke "Terpakai".
  /// Panggil ini saat kasir berhasil memindai / memverifikasi kode voucher.
  /// Nanti ganti dengan panggilan API ke backend.
  void markUsed(AppUser u, UserVoucher voucher) {
    if (voucher.used) return;
    voucher.used = true;
    voucher.usedAt = DateTime.now();
    notifyListeners();
  }

  /// Jumlah reward di katalog yang poinnya cukup untuk dibeli.
  int affordableCount(int points) =>
      catalog.where((r) => r.cost <= points).length;

  /// Reward untuk kamu: yang poinnya cukup dulu, lalu yang termurah.
  List<Reward> recommendedFor(int points, {int count = 3}) {
    final sorted = [...catalog]..sort((a, b) {
        final aOk = a.cost <= points ? 0 : 1;
        final bOk = b.cost <= points ? 0 : 1;
        if (aOk != bOk) return aOk.compareTo(bOk);
        // yang cukup: urutan katalog; yang belum cukup: termurah dulu
        if (aOk == 0) return a.id.compareTo(b.id);
        return a.cost.compareTo(b.cost);
      });
    return sorted.take(count).toList();
  }

  List<Reward> filter(RewardType? type) =>
      type == null ? catalog : catalog.where((r) => r.type == type).toList();

  static const _chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final math.Random _rng = math.Random();

  String _newCode() {
    String part() =>
        List.generate(4, (_) => _chars[_rng.nextInt(_chars.length)]).join();
    return 'GP-${part()}-${part()}';
  }

  /// Tukar poin dengan reward. Mengembalikan voucher baru, atau `null`
  /// kalau poin tidak cukup.
  UserVoucher? purchase(AppUser u, Reward reward) {
    final claims = ClaimService.instance;
    if (claims.pointsOf(u) < reward.cost) return null;

    // Poin berkurang + tercatat di Aktivitas Terakhir (Beranda).
    claims.addVoucher(
      u,
      title: 'Tukar voucher ${reward.title} ${reward.outlet}',
      cost: reward.cost,
    );

    final voucher = UserVoucher(
      code: _newCode(),
      reward: reward,
      boughtAt: DateTime.now(),
    );
    _list(u).add(voucher);
    notifyListeners();
    return voucher;
  }

  /// Dipanggil saat user mengganti email (Ubah Profil): voucher ikut pindah
  /// ke email baru.
  void moveUser(String oldEmail, String newEmail) {
    final from = oldEmail.toLowerCase();
    final to = newEmail.toLowerCase();
    if (from == to) return;
    final items = _byUser.remove(from);
    if (items != null) _byUser[to] = items;
    notifyListeners();
  }

  void reset(AppUser u) {
    _list(u).clear();
    notifyListeners();
  }

  /// SEMENTARA: voucher contoh (dipanggil bersama data contoh di tombol Scan).
  /// 3 voucher aktif + 1 voucher terpakai, supaya kedua tab "Voucher Saya"
  /// bisa dicoba.
  void loadDemo(AppUser u) {
    final list = _list(u)..clear();
    final now = DateTime.now();
    UserVoucher make(int id, {bool used = false}) => UserVoucher(
          code: _newCode(),
          reward: catalog.firstWhere((r) => r.id == id),
          boughtAt: now,
          used: used,
          usedAt: used ? now : null,
        );
    // Urutan tampil: yang terakhir ditambahkan muncul paling atas.
    list.add(make(4, used: true));
    list.add(make(1));
    list.add(make(11));
    list.add(make(5));
    notifyListeners();
  }
}
