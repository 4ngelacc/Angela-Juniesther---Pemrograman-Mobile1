import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/reward_service.dart';
import 'design_frame.dart';
import 'reward_widgets.dart';
import 'tuurn_graphics.dart';

/// Dialog yang ukurannya mengikuti skala desain (lebar acuan 412px),
/// supaya sama persis dengan halaman lain.
class _ScaledDialog extends StatelessWidget {
  const _ScaledDialog({
    required this.width,
    required this.height,
    required this.child,
  });

  final double width;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxWidth / kDesignWidth;
        return Center(
          child: SizedBox(
            width: width * scale,
            height: height * scale,
            child: FittedBox(
              fit: BoxFit.fill,
              child: SizedBox(
                width: width,
                height: height,
                child: Material(type: MaterialType.transparency, child: child),
              ),
            ),
          ),
        );
      },
    );
  }
}

const BoxDecoration _dialogCard = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(20)),
  boxShadow: [
    BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 3)),
  ],
);

Future<T?> _show<T>(
  BuildContext context,
  Widget Function(BuildContext) builder, {
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Tutup',
    barrierColor: const Color(0x33000000),
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, anim, _, child) =>
        FadeTransition(opacity: anim, child: child),
  );
}

// ---------------------------------------------------------------------------
// Detail Reward-1: "Tukar Voucher?"
// ---------------------------------------------------------------------------

/// Mengembalikan `true` kalau user menekan "Ya, Tukar".
Future<bool?> showTukarDialog(
  BuildContext context, {
  required Reward reward,
  required int points,
}) {
  return _show<bool>(
    context,
    (ctx) => _ScaledDialog(
      width: 321,
      height: 325,
      child: _TukarDialogBody(reward: reward, points: points),
    ),
  );
}

class _TukarDialogBody extends StatelessWidget {
  const _TukarDialogBody({required this.reward, required this.points});

  final Reward reward;
  final int points;

  Widget _row(double top, String label, String value, {bool bold = false}) {
    final style = inter(
      size: 14,
      weight: bold ? FontWeight.w700 : FontWeight.w400,
    );
    return Positioned(
      left: 50,
      right: 47,
      top: top,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final remaining = points - reward.cost;
    return Container(
      decoration: _dialogCard,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 34.5,
            child: Center(
              child: Text('Tukar Voucher?',
                  style: inter(size: 18, weight: FontWeight.w600)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 60,
            child: Center(
              child: Text('${reward.detailTitle} | ${reward.outlet}',
                  style: inter(size: 12)),
            ),
          ),
          // Kartu rincian poin
          Positioned(
            left: 28,
            top: 100,
            width: 268,
            height: 127,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 4,
                      offset: Offset(0, 2)),
                ],
              ),
            ),
          ),
          _row(118.5, 'Poin kamu', formatPoints(points)),
          _row(153.5, 'Harga voucher', '-${formatPoints(reward.cost)}'),
          _row(189.5, 'Sisa poin', formatPoints(remaining), bold: true),
          for (final y in const [143.0, 179.0])
            Positioned(
              left: 43,
              right: 40,
              top: y,
              height: 1,
              child: const ColoredBox(color: Color(0xFFE5E5E5)),
            ),
          // Tombol
          Positioned(
            left: 26,
            top: 256,
            width: 121,
            height: 38,
            child: _DialogButton(
              label: 'Batal',
              green: false,
              onTap: () => Navigator.of(context).pop(false),
            ),
          ),
          Positioned(
            left: 174,
            top: 256,
            width: 122,
            height: 38,
            child: _DialogButton(
              label: 'Ya, Tukar',
              green: true,
              onTap: () => Navigator.of(context).pop(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.green,
    required this.onTap,
  });

  final String label;
  final bool green;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
              color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Material(
        color: green ? AppColors.green : Colors.white,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Center(child: Text(label, style: inter(size: 16))),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// "Pakai" voucher: tampilkan kode untuk ditunjukkan ke kasir
// (tidak ada di file desain, dibuat dengan gaya yang sama)
// ---------------------------------------------------------------------------

Future<void> showVoucherCodeDialog(
  BuildContext context, {
  required UserVoucher voucher,
  required Color color,
}) {
  return _show<void>(
    context,
    (ctx) => _ScaledDialog(
      width: 321,
      height: 400,
      child: Container(
        decoration: _dialogCard,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 28,
              child: Center(
                child: Text('Pakai Voucher',
                    style: inter(size: 18, weight: FontWeight.w600)),
              ),
            ),
            Positioned(
              left: 71,
              top: 70,
              child: VoucherTicket(
                reward: voucher.reward,
                color: color,
                style: TicketStyle.large,
                code: voucher.code,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 300,
              child: Center(
                child: Text('Tunjukkan kode ini ke kasir sebelum membayar',
                    style: inter(size: 12, color: const Color(0xFF666666))),
              ),
            ),
            Positioned(
              left: 26,
              top: 336,
              width: 269,
              height: 40,
              child: _DialogButton(
                label: 'Tutup',
                green: true,
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Tampilkan kode voucher ke-[index] dari daftar voucher aktif.
Future<void> showVoucherCode(
        BuildContext context, UserVoucher voucher, int index) =>
    showVoucherCodeDialog(context,
        voucher: voucher, color: voucherColorAt(index));

// ---------------------------------------------------------------------------
// Popup "Voucher Berhasil Dipakai" (muncul di halaman Detail Voucher setelah
// voucher berhasil dipakai di kasir)
// ---------------------------------------------------------------------------

String _two(int n) => n.toString().padLeft(2, '0');

/// "25 Nov 2026, 14.30"
String _formatDateTime(DateTime d) =>
    '${formatDateLong(d)}, ${_two(d.hour)}.${_two(d.minute)}';

/// Selesai ditutup lewat tombol "Selesai" (tidak bisa ditutup dengan
/// menekan area luar, supaya user pasti melihat konfirmasinya).
Future<void> showVoucherUsedDialog(
  BuildContext context, {
  required UserVoucher voucher,
}) {
  final reward = voucher.reward;
  final usedAt = voucher.usedAt ?? DateTime.now();

  Widget row(double top, String label, String value) => Positioned(
        left: 50,
        right: 47,
        top: top,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: inter(size: 14)),
            Text(value, style: inter(size: 14, weight: FontWeight.w600)),
          ],
        ),
      );

  return _show<void>(
    context,
    (ctx) => _ScaledDialog(
      width: 321,
      height: 372,
      child: Container(
        decoration: _dialogCard,
        child: Stack(
          children: [
            // Badge centang
            const Positioned(
              left: 112.5,
              top: 30,
              child: SuccessBadge(size: 96),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 140,
              child: Center(
                child: Text('Voucher Berhasil Dipakai!',
                    style: inter(size: 20, weight: FontWeight.w600)),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: 172,
              child: Text(
                '${reward.ticketTitle} | ${reward.outlet}',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(size: 12, color: const Color(0xFF666666)),
              ),
            ),
            // Kartu rincian
            Positioned(
              left: 28,
              top: 204,
              width: 268,
              height: 90,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 4,
                        offset: Offset(0, 2)),
                  ],
                ),
              ),
            ),
            row(221, 'Kode', voucher.code),
            const Positioned(
              left: 43,
              right: 40,
              top: 249,
              height: 1,
              child: ColoredBox(color: Color(0xFFE5E5E5)),
            ),
            row(263, 'Waktu', _formatDateTime(usedAt)),
            // Tombol
            Positioned(
              left: 26,
              top: 316,
              width: 269,
              height: 40,
              child: _DialogButton(
                label: 'Selesai',
                green: true,
                onTap: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      ),
    ),
    barrierDismissible: false,
  );
}
