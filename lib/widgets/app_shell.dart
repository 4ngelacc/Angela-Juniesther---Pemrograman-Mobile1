import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/claim_service.dart';
import '../services/reward_service.dart';
import '../pages/reward_page.dart';
import 'design_frame.dart';
import 'glow_background.dart';
import '../pages/scan_page.dart';

enum NavTab { home, merchant, scan, reward, profile }

/// Tinggi area navigasi bawah pada desain (termasuk lingkaran Scan yang menonjol).
const double _kNavHeight = 109;

/// Kerangka halaman utama (Beranda, Dampak, dst):
/// background glow + konten berukuran desain 412px yang diskalakan mengikuti
/// lebar layar + navigasi bawah.
///
/// [children] memakai koordinat desain (Positioned dengan left/top dari
/// screenshot 412 x 917).
class TuurnScaffold extends StatelessWidget {
  const TuurnScaffold({
    super.key,
    required this.user,
    required this.current,
    required this.children,
    this.designHeight = 917,
    this.glows,
  });

  final AppUser user;
  final NavTab current;
  final List<Widget> children;
  final double designHeight;

  /// Background glow. Default: preset login (kuning kanan-atas, hijau kiri-bawah).
  final List<GlowSpec>? glows;

  void _onTab(BuildContext context, NavTab tab) {
    final messenger = ScaffoldMessenger.of(context);
    switch (tab) {
      case NavTab.home:
        if (current != NavTab.home) {
          Navigator.of(context).popUntil((r) => r.isFirst);
        }
        break;
      case NavTab.scan:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ScanPage(user: user)),
        );
        break;
      case NavTab.reward:
        if (current == NavTab.reward) {
          // Sudah di area Reward: kembali ke halaman Reward utama.
          Navigator.of(context).popUntil(
            (r) => r.isFirst || r.settings.name == RewardPage.routeName,
          );
        } else {
          Navigator.of(context).push(RewardPage.route(user));
        }
        break;
      default:
        final name = {
          NavTab.merchant: 'Merchant',
          NavTab.profile: 'Profile',
        }[tab]!;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Halaman $name belum tersedia')));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Status bar pada desain tingginya sekitar 24px; kalau perangkat punya
    // status bar lebih tinggi, konten digeser sedikit.
    final extraTop = math.max(MediaQuery.paddingOf(context).top - 24, 0.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: GlowBackground(
        glows: glows ?? GlowPresets.login,
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(top: extraTop),
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: kDesignWidth,
                    height: designHeight,
                    child: Stack(clipBehavior: Clip.none, children: children),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FittedBox(
                fit: BoxFit.fitWidth,
                child: SizedBox(
                  width: kDesignWidth,
                  height: _kNavHeight,
                  child: _BottomNav(
                    current: current,
                    onTap: (t) => _onTab(context, t),
                    onScanLongPress: () {
                      // SEMENTARA: isi data contoh untuk melihat grafik.
                      ClaimService.instance.loadDemo(user);
                      RewardService.instance.loadDemo(user);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(const SnackBar(
                            content: Text('Data contoh dimuat')));
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.current,
    required this.onTap,
    required this.onScanLongPress,
  });

  final NavTab current;
  final ValueChanged<NavTab> onTap;
  final VoidCallback onScanLongPress;

  static const _inactive = Color(0xFFCCCCCC);

  /// Ikon tab: tab aktif = SOLID hijau, tab lain = OUTLINE abu.
  Widget _icon(NavTab tab, bool active, String asset, double iconW, Color color) {
    switch (tab) {
      case NavTab.home:
        // Aktif: PNG rumah solid. Tidak aktif: rumah outline (digambar).
        return active
            ? Image.asset(asset,
                width: iconW, height: 25, color: color, fit: BoxFit.contain)
            : CustomPaint(
                size: Size(iconW, 25),
                painter: _OutlineHomePainter(color),
              );
      case NavTab.merchant:
        // Aktif: toko solid (digambar). Tidak aktif: PNG outline.
        return active
            ? CustomPaint(
                size: Size(iconW, 25),
                painter: _FilledStorePainter(color),
              )
            : Image.asset(asset,
                width: iconW, height: 25, color: color, fit: BoxFit.contain);
      case NavTab.reward:
        // Aktif: hadiah solid (digambar). Tidak aktif: PNG outline.
        return active
            ? CustomPaint(
                size: Size(iconW, 25),
                painter: _FilledGiftPainter(color),
              )
            : Image.asset(asset,
                width: iconW, height: 25, color: color, fit: BoxFit.contain);
      case NavTab.profile:
        // Aktif: orang solid (digambar). Tidak aktif: PNG outline.
        return active
            ? CustomPaint(
                size: Size(iconW, 25),
                painter: _FilledProfilePainter(color),
              )
            : Image.asset(asset,
                width: iconW, height: 25, color: color, fit: BoxFit.contain);
      case NavTab.scan:
        return const SizedBox.shrink();
    }
  }

  Widget _item(NavTab tab, String label, String asset, double cx, double iconW) {
    final active = tab == current;
    final color = active ? AppColors.brandGreen : _inactive;
    return Positioned(
      left: cx - 40,
      top: 46,
      width: 80,
      height: 63,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(tab),
        child: Column(
          children: [
            const SizedBox(height: 8),
            SizedBox(
              height: 25,
              width: iconW,
              child: _icon(tab, active, asset, iconW, color),
            ),
            const SizedBox(height: 4),
            Text(label,
                style: inter(size: 12, color: color, height: 14 / 12)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Bar putih
        const Positioned(
          left: 0,
          right: 0,
          top: 40,
          bottom: 0,
          child: ColoredBox(color: Colors.white),
        ),
        // Cincin putih di belakang tombol Scan
        Positioned(
          left: 206 - 37.5,
          top: 0.5,
          child: Container(
            width: 75,
            height: 75,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
        ),
        _item(NavTab.home, 'Home', 'assets/images/nav_home.png', 46, 25),
        _item(NavTab.merchant, 'Merchant', 'assets/images/nav_merchant.png', 127, 28),
        _item(NavTab.reward, 'Reward', 'assets/images/nav_reward.png', 285, 25),
        _item(NavTab.profile, 'Profile', 'assets/images/nav_profile.png', 356, 25),
        // Tombol Scan
        Positioned(
          left: 176,
          top: 8,
          child: GestureDetector(
            onTap: () => onTap(NavTab.scan),
            onLongPress: onScanLongPress,
            child: Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                color: Color(0xFFA8DE8A),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Image.asset('assets/images/ic_qr.png',
                  width: 28, height: 28, color: AppColors.dark),
            ),
          ),
        ),
        Positioned(
          left: 206 - 40,
          top: 83,
          width: 80,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(NavTab.scan),
            child: Text('Scan',
                textAlign: TextAlign.center,
                style: inter(size: 12, color: _inactive, height: 14 / 12)),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Ikon navigasi yang digambar langsung (outline abu / solid hijau)
// ---------------------------------------------------------------------------

/// Rumah OUTLINE (tab Home tidak aktif).
class _OutlineHomePainter extends CustomPainter {
  const _OutlineHomePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Digambar pada kotak 25 x 25, lalu diskalakan mengikuti ukuran.
    canvas.scale(size.width / 25, size.height / 25);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      // Atap
      ..moveTo(2.5, 12.5)
      ..lineTo(12.5, 3.2)
      ..lineTo(22.5, 12.5)
      // Dinding kiri, lantai, dinding kanan
      ..moveTo(5, 10.8)
      ..lineTo(5, 22)
      ..lineTo(20, 22)
      ..lineTo(20, 10.8)
      // Cerobong
      ..moveTo(17, 7.2)
      ..lineTo(17, 4.2)
      ..lineTo(19.6, 4.2)
      ..lineTo(19.6, 9.4)
      // Pintu
      ..moveTo(9.7, 22)
      ..lineTo(9.7, 17.4)
      ..quadraticBezierTo(9.7, 15, 12.5, 15)
      ..quadraticBezierTo(15.3, 15, 15.3, 17.4)
      ..lineTo(15.3, 22);

    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _OutlineHomePainter old) => old.color != color;
}

/// Toko SOLID (tab Merchant aktif).
class _FilledStorePainter extends CustomPainter {
  const _FilledStorePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Digambar pada kotak 28 x 25.
    canvas.scale(size.width / 28, size.height / 25);
    final fill = Paint()..color = color;

    // Garis atas
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(4, 1.5, 20, 2.4), const Radius.circular(1)),
        fill);

    // Kanopi
    final awning = Path()
      ..moveTo(4.5, 5.5)
      ..lineTo(23.5, 5.5)
      ..lineTo(26.5, 11.5)
      ..quadraticBezierTo(26.5, 13, 25, 13)
      ..lineTo(3, 13)
      ..quadraticBezierTo(1.5, 13, 1.5, 11.5)
      ..close();
    canvas.drawPath(awning, fill);

    // Badan toko dengan lubang pintu
    final body = Path()..addRect(const Rect.fromLTWH(3.5, 14.2, 21, 9.6));
    final door = Path()..addRect(const Rect.fromLTWH(10.5, 16.4, 7, 7.4));
    canvas.drawPath(
        Path.combine(PathOperation.difference, body, door), fill);
  }

  @override
  bool shouldRepaint(covariant _FilledStorePainter old) => old.color != color;
}

/// Hadiah SOLID (tab Reward aktif).
class _FilledGiftPainter extends CustomPainter {
  const _FilledGiftPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Digambar pada kotak 25 x 25, lalu diskalakan mengikuti ukuran.
    canvas.scale(size.width / 25, size.height / 25);

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;

    // Pita (dua lengkungan di atas)
    canvas.drawOval(const Rect.fromLTWH(5.6, 1.8, 6.6, 5.6), stroke);
    canvas.drawOval(const Rect.fromLTWH(12.8, 1.8, 6.6, 5.6), stroke);

    // Tutup kotak (kiri & kanan, ada celah di tengah)
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(1, 8, 10.6, 5.2), const Radius.circular(1)),
        fill);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(13.4, 8, 10.6, 5.2), const Radius.circular(1)),
        fill);

    // Badan kotak (kiri & kanan)
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 14.4, 9.1, 9.6), const Radius.circular(1)),
        fill);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(13.4, 14.4, 9.1, 9.6), const Radius.circular(1)),
        fill);
  }

  @override
  bool shouldRepaint(covariant _FilledGiftPainter old) => old.color != color;
}

/// Orang SOLID (tab Profile aktif).
class _FilledProfilePainter extends CustomPainter {
  const _FilledProfilePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Digambar pada kotak 25 x 25.
    canvas.scale(size.width / 25, size.height / 25);
    final fill = Paint()..color = color;

    // Kepala
    canvas.drawCircle(const Offset(12.5, 7), 4.8, fill);

    // Badan
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 14.5, 20, 8.5), const Radius.circular(4)),
        fill);
  }

  @override
  bool shouldRepaint(covariant _FilledProfilePainter old) =>
      old.color != color;
}
