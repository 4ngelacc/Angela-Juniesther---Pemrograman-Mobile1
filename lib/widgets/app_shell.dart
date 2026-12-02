import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/claim_service.dart';
import '../services/reward_service.dart';
import '../pages/merchant_page.dart';
import '../pages/profile_page.dart';
import '../pages/reward_page.dart';
import 'design_frame.dart';
import 'glow_background.dart';
import 'page_header.dart';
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
    this.resizeToAvoidBottomInset = true,
  });

  final AppUser user;
  final NavTab current;
  final List<Widget> children;
  final double designHeight;

  /// Background glow. Default: preset login (kuning kanan-atas, hijau kiri-bawah).
  final List<GlowSpec>? glows;

  /// `false` = keyboard menimpa halaman (navigasi tidak ikut naik).
  final bool resizeToAvoidBottomInset;

  void _onTab(BuildContext context, NavTab tab) {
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
      case NavTab.merchant:
        if (current == NavTab.merchant) {
          // Sudah di area Merchant: kembali ke daftar Merchant.
          Navigator.of(context).popUntil(
            (r) => r.isFirst || r.settings.name == MerchantPage.routeName,
          );
        } else {
          Navigator.of(context).push(MerchantPage.route(user));
        }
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
      case NavTab.profile:
        if (current == NavTab.profile) {
          // Sudah di area Profil: kembali ke halaman Profil utama.
          Navigator.of(context).popUntil(
            (r) => r.isFirst || r.settings.name == ProfilePage.routeName,
          );
        } else {
          Navigator.of(context).push(ProfilePage.route(user));
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Status bar pada desain tingginya sekitar 24px; kalau perangkat punya
    // status bar lebih tinggi, konten digeser sedikit.
    final extraTop = math.max(MediaQuery.paddingOf(context).top - 24, 0.0);

    // Header / status bar dipisah dari konten supaya TIDAK ikut ter-scroll.
    final split = splitStickyHeaders(children);

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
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
                    child: Stack(clipBehavior: Clip.none, children: split.content),
                  ),
                ),
              ),
            ),
            // Header menempel di atas (tidak ikut scroll)
            if (split.headers.isNotEmpty)
              buildStickyHeaderLayer(
                headers: split.headers,
                extraTop: extraTop,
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

/// Navigasi bawah (interaktif):
/// - pill hijau + garis kuning di atasnya GESER mengikuti tab yang disentuh
/// - ikon membesar (bouncy) saat aktif, mengecil saat ditekan
/// - ikon outline <-> solid berganti dengan animasi scale + fade
/// - tombol Scan: efek denyut (pulse), mengecil saat ditekan, ada glow hijau
/// - getaran halus (haptic) saat tap
class _BottomNav extends StatefulWidget {
  const _BottomNav({
    required this.current,
    required this.onTap,
    required this.onScanLongPress,
  });

  final NavTab current;
  final ValueChanged<NavTab> onTap;
  final VoidCallback onScanLongPress;

  @override
  State<_BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<_BottomNav> with TickerProviderStateMixin {
  static const Color _inactive = Color(0xFFCCCCCC);
  static const Color _activeColor = AppColors.link; // hijau tua dari palet

  /// Posisi tengah (x) tiap tab pada koordinat desain 412px.
  static const Map<NavTab, double> _cx = {
    NavTab.home: 46,
    NavTab.merchant: 127,
    NavTab.reward: 285,
    NavTab.profile: 356,
  };

  // Animasi muncul pertama kali (pill + garis indikator "pop in").
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );
  late final Animation<double> _introScale =
      CurvedAnimation(parent: _intro, curve: Curves.easeOutBack);

  // Denyut halus di belakang tombol Scan.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  NavTab? _preview; // tab yang baru disentuh (pill langsung geser ke sini)
  NavTab? _pressed; // tab yang sedang ditekan
  bool _scanPressed = false;

  @override
  void initState() {
    super.initState();
    _intro.forward();
    _pulse.repeat();
  }

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _handleTap(NavTab tab) {
    HapticFeedback.selectionClick();
    if (tab != widget.current) {
      setState(() => _preview = tab);
      // Kalau halaman tujuan belum tersedia (tetap di halaman ini),
      // pill kembali ke tab yang sebenarnya aktif.
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted) setState(() => _preview = null);
      });
    }
    widget.onTap(tab);
  }

  /// Ikon tab: tab aktif = SOLID, tab lain = OUTLINE.
  Widget _icon(NavTab tab, bool active, String asset, double iconW, Color color) {
    switch (tab) {
      case NavTab.home:
        return active
            ? Image.asset(asset,
                width: iconW, height: 25, color: color, fit: BoxFit.contain)
            : CustomPaint(
                size: Size(iconW, 25),
                painter: _OutlineHomePainter(color),
              );
      case NavTab.merchant:
        return active
            ? CustomPaint(
                size: Size(iconW, 25),
                painter: _FilledStorePainter(color),
              )
            : Image.asset(asset,
                width: iconW, height: 25, color: color, fit: BoxFit.contain);
      case NavTab.reward:
        return active
            ? CustomPaint(
                size: Size(iconW, 25),
                painter: _FilledGiftPainter(color),
              )
            : Image.asset(asset,
                width: iconW, height: 25, color: color, fit: BoxFit.contain);
      case NavTab.profile:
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
    final active = tab == (_preview ?? widget.current);
    final pressed = _pressed == tab;
    final color = active ? _activeColor : _inactive;

    return Positioned(
      left: cx - 40,
      top: 42,
      width: 80,
      height: 67,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = tab),
        onTapUp: (_) => setState(() => _pressed = null),
        onTapCancel: () => setState(() => _pressed = null),
        onTap: () => _handleTap(tab),
        child: Column(
          children: [
            const SizedBox(height: 12),
            AnimatedScale(
              scale: pressed ? 0.82 : (active ? 1.1 : 1.0),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: SizedBox(
                height: 25,
                width: iconW,
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: color),
                  duration: const Duration(milliseconds: 250),
                  builder: (context, c, _) => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey<bool>(active),
                      child: _icon(tab, active, asset, iconW, c ?? color),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 220),
              style: inter(
                size: 12,
                weight: active ? FontWeight.w600 : FontWeight.w400,
                color: color,
                height: 14 / 12,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = _preview ?? widget.current;
    final targetX = _cx[target];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Bar putih melengkung + tonjolan di belakang tombol Scan + shadow lembut
        const Positioned.fill(
          child: CustomPaint(painter: _NavBarPainter()),
        ),

        if (targetX != null) ...[
          // Pill hijau di belakang ikon aktif (geser antar tab)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            left: targetX - 32,
            top: 50.5,
            width: 64,
            height: 32,
            child: FadeTransition(
              opacity: _intro,
              child: ScaleTransition(
                scale: _introScale,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.brandGreen.withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ),
          // Garis kuning kecil di tepi atas bar (indikator tab)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
            left: targetX - 11,
            top: 40,
            width: 22,
            height: 3.5,
            child: FadeTransition(
              opacity: _intro,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        ],

        _item(NavTab.home, 'Home', 'assets/images/nav_home.png', 46, 25),
        _item(NavTab.merchant, 'Merchant', 'assets/images/nav_merchant.png', 127, 28),
        _item(NavTab.reward, 'Reward', 'assets/images/nav_reward.png', 285, 25),
        _item(NavTab.profile, 'Profile', 'assets/images/nav_profile.png', 356, 25),

        // Denyut di belakang tombol Scan
        Positioned(
          left: 176,
          top: 8,
          width: 60,
          height: 60,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final t = Curves.easeOut.transform(_pulse.value);
                return Opacity(
                  opacity: (0.35 * (1 - t)).clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 1 + 0.5 * t,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.brandGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Tombol Scan
        Positioned(
          left: 176,
          top: 8,
          child: GestureDetector(
            onTapDown: (_) => setState(() => _scanPressed = true),
            onTapUp: (_) => setState(() => _scanPressed = false),
            onTapCancel: () => setState(() => _scanPressed = false),
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onTap(NavTab.scan);
            },
            onLongPress: () {
              HapticFeedback.mediumImpact();
              widget.onScanLongPress();
            },
            child: AnimatedScale(
              scale: _scanPressed ? 0.9 : 1.0,
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOutBack,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFC4EBAC), AppColors.brandGreen],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.brandGreen.withValues(alpha: 0.55),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Image.asset('assets/images/ic_qr.png',
                    width: 28, height: 28, color: AppColors.dark),
              ),
            ),
          ),
        ),
        Positioned(
          left: 206 - 40,
          top: 83,
          width: 80,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onTap(NavTab.scan);
            },
            child: Text('Scan',
                textAlign: TextAlign.center,
                style: inter(size: 12, color: _inactive, height: 14 / 12)),
          ),
        ),
      ],
    );
  }
}

/// Bar putih dengan sudut atas melengkung + tonjolan bulat di tengah
/// (tempat tombol Scan) + bayangan lembut ke atas.
class _NavBarPainter extends CustomPainter {
  const _NavBarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bar = Path()
      ..addRRect(RRect.fromLTRBAndCorners(
        0,
        40,
        size.width,
        size.height,
        topLeft: const Radius.circular(26),
        topRight: const Radius.circular(26),
      ));
    final bump = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(size.width / 2, 38),
        radius: 37.5,
      ));
    final shape = Path.combine(PathOperation.union, bar, bump);

    // Bayangan lembut
    canvas.drawPath(
      shape.shift(const Offset(0, -2)),
      Paint()
        ..color = const Color(0x24333331)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    // Badan bar
    canvas.drawPath(shape, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _NavBarPainter old) => false;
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
