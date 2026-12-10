import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/reward_service.dart';
import '../widgets/glow_background.dart';
import '../widgets/plain_scaffold.dart';
import '../widgets/reward_dialogs.dart';
import '../widgets/reward_widgets.dart';

/// Detail Voucher (desain "Detail Voucher"): banner, nama voucher, kode unik
/// dan QR yang ditunjukkan ke kasir. Dibuka dari tombol "Gunakan" di
/// halaman Voucher Saya.
///
/// Setelah voucher berhasil dipakai, muncul popup "Voucher Berhasil Dipakai",
/// lalu voucher pindah ke tab "Terpakai".
class VoucherDetailPage extends StatefulWidget {
  const VoucherDetailPage({
    super.key,
    required this.user,
    required this.voucher,
  });

  final AppUser user;
  final UserVoucher voucher;

  @override
  State<VoucherDetailPage> createState() => _VoucherDetailPageState();
}

class _VoucherDetailPageState extends State<VoucherDetailPage> {
  bool _busy = false;

  /// Dipanggil saat voucher berhasil dipakai di kasir.
  ///
  /// SEMENTARA (belum ada backend): kasir dianggap sudah memindai kalau
  /// kotak hijau berisi QR ditekan. Nanti panggil fungsi ini dari hasil
  /// verifikasi server (mis. polling / notifikasi bahwa kode sudah dipakai).
  Future<void> _onVoucherUsed() async {
    if (_busy || widget.voucher.used) return;
    _busy = true;

    final nav = Navigator.of(context);
    RewardService.instance.markUsed(widget.user, widget.voucher);

    await showVoucherUsedDialog(context, voucher: widget.voucher);

    // Selesai -> kembali ke Voucher Saya (voucher sudah ada di "Terpakai").
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final voucher = widget.voucher;
    final reward = voucher.reward;

    return PlainScaffold(
      glows: GlowPresets.rewardDetail,
      children: [
        ...buildRewardHeader(context: context, title: 'Voucher Saya'),

        // Banner
        Positioned(
          left: 25,
          top: 116,
          width: 362,
          height: 98,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: kFieldShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset('assets/images/banner.png', fit: BoxFit.cover),
            ),
          ),
        ),

        // Nama voucher, outlet, masa berlaku
        Positioned(
          left: 0,
          right: 0,
          top: 274,
          child: Center(
            child: Text(
              reward.ticketTitle,
              style: inter(size: 18, weight: FontWeight.w600),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 302.5,
          child: Center(child: Text(reward.outlet, style: inter(size: 12))),
        ),
        Positioned(
          left: 140,
          top: 323,
          width: 130,
          height: 15,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.green,
              borderRadius: BorderRadius.circular(7.5),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 3,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Text(
              'Berlaku s.d. ${formatDateLong(reward.voucherUntil)}',
              style: inter(size: 10, height: 1.0),
            ),
          ),
        ),

        // Garis pemisah
        const Positioned(
          left: 35,
          top: 366,
          width: 341,
          height: 1,
          child: ColoredBox(color: Color(0xFF999998)),
        ),

        // Kode unik
        Positioned(
          left: 0,
          right: 0,
          top: 393,
          child: Center(
            child: Text('Kode Unik Voucher', style: inter(size: 12)),
          ),
        ),
        Positioned(
          left: 106,
          top: 416,
          width: 197,
          height: 42,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF999998), width: 1),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 3,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Text(voucher.code, style: inter(size: 20)),
          ),
        ),

        // Panel hijau berisi QR
        Positioned(
          left: 81,
          top: 490,
          width: 248,
          height: 272,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onVoucherUsed,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 4,
                      offset: Offset(0, 2)),
                ],
              ),
              child: Stack(
                children: [
                  // Kartu putih + QR
                  Positioned(
                    left: 33.5,
                    top: 25,
                    width: 180,
                    height: 180,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x40000000),
                              blurRadius: 3,
                              offset: Offset(0, 2)),
                        ],
                      ),
                      child: QrImageView(
                        data: voucher.code,
                        version: QrVersions.auto,
                        padding: EdgeInsets.zero,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Colors.black,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  // Keterangan
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 223,
                    child: Text(
                      'Tunjukan kode / QR ini langsung ke\n'
                      'kasir sebelum membayar',
                      textAlign: TextAlign.center,
                      style: inter(
                          size: 12, color: const Color(0xFF3F3F3D), height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
