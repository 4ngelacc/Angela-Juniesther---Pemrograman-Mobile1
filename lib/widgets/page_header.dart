import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'design_frame.dart';

/// Batas bawah bar header pada koordinat desain (412 x 917).
const double kHeaderBottom = 90;

/// Ubah ke `true` kalau status bar buatan (jam, sinyal, wifi, baterai) mau
/// SELALU digambar. Biarkan `false` supaya status bar buatan hanya muncul
/// kalau perangkat tidak punya status bar sendiri (Chrome / Windows /
/// preview desktop). Di HP asli, status bar asli dari Android yang tampil.
const bool kForceFakeStatusBar = false;

/// Header halaman sesuai desain: bar putih datar dari paling atas layar
/// (status bar ikut putih) + panah kembali polos + judul di tengah.
///
/// Panggil PALING PERTAMA di daftar `children` (supaya bar berada di
/// belakang konten lain). Koordinat mengikuti desain 412 x 917.
List<Widget> buildPageHeader({
  required BuildContext context,
  required String title,
  bool showBack = true,
  IconData icon = Icons.arrow_back,
  Color? titleColor,
}) {
  final hasSystemStatusBar = MediaQuery.paddingOf(context).top > 0;
  final showFakeStatusBar = kForceFakeStatusBar || !hasSystemStatusBar;

  return [
    // Bar putih. Dibuat memanjang ke atas supaya area status bar ikut putih.
    const Positioned(
      left: 0,
      width: kDesignWidth,
      top: -400,
      height: 400 + kHeaderBottom,
      child: _HeaderBar(),
    ),
    if (showFakeStatusBar) ..._fakeStatusBar(),
    if (showBack)
      Positioned(
        left: 20,
        top: 53,
        width: 44,
        height: 36,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: Center(child: Icon(icon, size: 26, color: AppColors.dark)),
        ),
      ),
    Positioned(
      left: 0,
      right: 0,
      top: 59,
      child: Center(
        child: Text(
          title,
          style: inter(size: 20, color: titleColor ?? AppColors.dark),
        ),
      ),
    ),
  ];
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x14333331),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Status bar buatan (jam kiri; sinyal, wifi, baterai kanan)
// ---------------------------------------------------------------------------

String _timeNow() {
  final t = DateTime.now();
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

List<Widget> _fakeStatusBar() {
  return [
    Positioned(
      left: 22,
      top: 14,
      child: Text(
        _timeNow(),
        style: inter(size: 16, weight: FontWeight.w600),
      ),
    ),
    const Positioned(
      right: 18,
      top: 13,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.signal_cellular_alt_rounded,
              size: 18, color: AppColors.dark),
          SizedBox(width: 4),
          Icon(Icons.wifi_rounded, size: 18, color: AppColors.dark),
          SizedBox(width: 4),
          Icon(Icons.battery_full_rounded, size: 22, color: AppColors.dark),
        ],
      ),
    ),
  ];
}
