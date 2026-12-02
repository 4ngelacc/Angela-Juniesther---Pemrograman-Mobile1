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
/// Panggil PALING PERTAMA di daftar `children`. [TuurnScaffold] dan
/// [PlainScaffold] otomatis memindahkannya ke lapisan atas yang TIDAK ikut
/// ter-scroll (header menempel).
List<Widget> buildPageHeader({
  required BuildContext context,
  required String title,
  bool showBack = true,
  IconData icon = Icons.arrow_back,
  Color? titleColor,
}) {
  return [
    PageHeader(
      title: title,
      icon: icon,
      titleColor: titleColor,
      onBack: showBack ? () => Navigator.of(context).maybePop() : null,
    ),
  ];
}

/// Penanda header / status bar. Isinya digambar oleh scaffold di lapisan
/// yang menempel di atas (tidak ikut scroll). Kalau dipakai di Stack biasa
/// (tanpa scaffold), ia menggambar dirinya sendiri di tempat.
class PageHeader extends StatelessWidget {
  /// Header lengkap: bar putih + status bar + panah kembali + judul.
  const PageHeader({
    super.key,
    required this.title,
    this.onBack,
    this.icon = Icons.arrow_back,
    this.titleColor,
  }) : statusBarOnly = false;

  /// Hanya status bar (jam, sinyal, wifi, baterai) dengan latar TRANSPARAN.
  /// Dipakai di Beranda.
  const PageHeader.statusBar({super.key})
      : title = '',
        onBack = null,
        icon = Icons.arrow_back,
        titleColor = null,
        statusBarOnly = true;

  final String title;
  final VoidCallback? onBack;
  final IconData icon;
  final Color? titleColor;
  final bool statusBarOnly;

  /// Lapisan-lapisan (Positioned) dalam koordinat desain 412 px.
  List<Widget> layers(BuildContext context) {
    final hasSystemStatusBar = MediaQuery.paddingOf(context).top > 0;
    final showFakeStatusBar = kForceFakeStatusBar || !hasSystemStatusBar;

    return [
      if (!statusBarOnly)
        // Bar putih. Memanjang ke atas supaya area status bar ikut putih.
        const Positioned(
          left: 0,
          width: kDesignWidth,
          top: -400,
          height: 400 + kHeaderBottom,
          child: _HeaderBar(),
        ),
      if (showFakeStatusBar) ..._fakeStatusBar(),
      if (!statusBarOnly && onBack != null)
        Positioned(
          left: 20,
          top: 53,
          width: 44,
          height: 36,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onBack,
            child: Center(child: Icon(icon, size: 26, color: AppColors.dark)),
          ),
        ),
      if (!statusBarOnly)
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

  @override
  Widget build(BuildContext context) {
    // Dipakai kalau TIDAK di dalam scaffold (mis. Detail Merchant).
    return Positioned.fill(
      child: Stack(clipBehavior: Clip.none, children: layers(context)),
    );
  }
}

/// Hasil pemisahan: konten yang di-scroll vs header yang menempel.
class StickySplit {
  const StickySplit(this.content, this.headers);

  final List<Widget> content;
  final List<PageHeader> headers;
}

StickySplit splitStickyHeaders(List<Widget> children) {
  final content = <Widget>[];
  final headers = <PageHeader>[];
  for (final c in children) {
    if (c is PageHeader) {
      headers.add(c);
    } else {
      content.add(c);
    }
  }
  return StickySplit(content, headers);
}

/// Lapisan header yang menempel di atas layar (tidak ikut scroll).
/// [extraTop] sama dengan yang dipakai scaffold untuk menggeser konten.
Widget buildStickyHeaderLayer({
  required List<PageHeader> headers,
  required double extraTop,
}) {
  return Positioned(
    top: 0,
    left: 0,
    right: 0,
    child: Padding(
      padding: EdgeInsets.only(top: extraTop),
      child: FittedBox(
        fit: BoxFit.fitWidth,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: kDesignWidth,
          height: kHeaderBottom,
          child: Builder(
            builder: (context) => Stack(
              clipBehavior: Clip.none,
              children: [for (final h in headers) ...h.layers(context)],
            ),
          ),
        ),
      ),
    ),
  );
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
