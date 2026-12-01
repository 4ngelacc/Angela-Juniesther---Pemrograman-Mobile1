import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/reward_service.dart';
import 'reward_widgets.dart';

// ---------------------------------------------------------------------------
// Logo outlet (kiri kartu voucher)
// ---------------------------------------------------------------------------

/// Logo outlet di kartu "Voucher Saya".
/// Kopi Kenangan = hati merah, Tea Break = logo gambar, outlet lain =
/// lingkaran berisi inisial (ganti dengan logo asli bila sudah ada).
class OutletLogo extends StatelessWidget {
  const OutletLogo({super.key, required this.outlet});

  final String outlet;

  @override
  Widget build(BuildContext context) {
    switch (outlet) {
      case 'Kopi Kenangan':
        return const HeartLogo();
      case 'Tea Break':
        return Image.asset(
          'assets/images/logo_teabreak.png',
          width: 74,
          fit: BoxFit.contain,
        );
      default:
        return Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.green,
            shape: BoxShape.circle,
          ),
          child: Text(
            outlet.isEmpty ? '?' : outlet[0].toUpperCase(),
            style: inter(size: 24, weight: FontWeight.w700),
          ),
        );
    }
  }
}

// ---------------------------------------------------------------------------
// Kartu voucher putih di halaman Voucher Saya (343 x 115)
// ---------------------------------------------------------------------------

const List<BoxShadow> _softShadow = [
  BoxShadow(color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 2)),
];

/// Kartu voucher milik user.
/// - Tab Aktif: tombol kuning "Gunakan" (isi [onGunakan]).
/// - Tab Terpakai: [onGunakan] dikosongkan -> tampil badge "Terpakai".
class MyVoucherCard extends StatelessWidget {
  const MyVoucherCard({super.key, required this.voucher, this.onGunakan});

  final UserVoucher voucher;
  final VoidCallback? onGunakan;

  static const double width = 343;
  static const double height = 115;

  @override
  Widget build(BuildContext context) {
    final reward = voucher.reward;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Kartu putih dengan lekukan kiri-kanan
          const Positioned.fill(
            child: CustomPaint(
              painter: TicketPainter(
                color: Colors.white,
                radius: 12,
                notchR: 12.5,
                shadowColor: Color(0x33000000),
              ),
            ),
          ),

          // Logo outlet
          Positioned(
            left: 16,
            top: 0,
            width: 80,
            height: height,
            child: Center(child: OutletLogo(outlet: reward.outlet)),
          ),

          // Garis putus-putus vertikal
          const Positioned(
            left: 99,
            top: 13,
            width: 3,
            height: 92,
            child: CustomPaint(
              painter: DashedLinePainter(
                color: Color(0xFF666666),
                vertical: true,
                dash: 6,
                gap: 6,
                thickness: 2,
              ),
            ),
          ),

          // Judul, outlet, masa berlaku
          Positioned(
            left: 112,
            right: 10,
            top: 19,
            child: Text(
              reward.ticketTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(
                  size: 14, weight: FontWeight.w700, color: Colors.black),
            ),
          ),
          Positioned(
            left: 112,
            top: 38,
            child: Text(reward.outlet,
                style: inter(size: 12, color: Colors.black)),
          ),
          Positioned(
            left: 112,
            top: 54.5,
            child: Text(
              'Berlaku s.d. ${formatDateLong(reward.voucherUntil)}',
              style: inter(size: 10, color: const Color(0xFF777777)),
            ),
          ),

          // Kode voucher (pill putih bergaris)
          Positioned(
            left: 112,
            top: 76,
            width: 112,
            height: 19,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFF7A7A7A), width: 1),
                boxShadow: _softShadow,
              ),
              child: Text(voucher.code, style: inter(size: 12)),
            ),
          ),

          // Tombol "Gunakan" atau badge "Terpakai"
          if (onGunakan != null)
            Positioned(
              left: 240,
              top: 76,
              width: 75,
              height: 19,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onGunakan,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: _softShadow,
                  ),
                  child: Text('Gunakan', style: inter(size: 12)),
                ),
              ),
            )
          else
            Positioned(
              left: 250,
              top: 80,
              width: 55,
              height: 13,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: _softShadow,
                ),
                child: Text('Terpakai', style: inter(size: 8, height: 1.0)),
              ),
            ),
        ],
      ),
    );
  }
}
