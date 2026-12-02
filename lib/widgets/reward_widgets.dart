import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';  
import '../services/reward_service.dart';
import 'home_widgets.dart';
import 'profile_widgets.dart';   

/// Abu-abu teks kecil (nama outlet, dst) pada desain Reward.
const Color kRewardGray = Color(0xFF8C8C8C);

/// Warna voucher bergantian: hijau, kuning, hijau, ...
Color voucherColorAt(int index) =>
    index.isEven ? AppColors.green : AppColors.yellow;

// ---------------------------------------------------------------------------
// Header & kartu poin (dipakai Reward & Katalog Reward)
// ---------------------------------------------------------------------------

/// Header halaman: panah kembali (opsional) + judul di tengah.
/// Koordinat desain 412 x 917.
List<Widget> buildRewardHeader({
  required BuildContext context,
  required String title,
  bool showBack = true,
}) {
  return [
    if (showBack)
      Positioned(
        left: 20,
        top: 53,
        width: 44,
        height: 36,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: const Center(
            child: Icon(Icons.arrow_back, size: 26, color: AppColors.dark),
          ),
        ),
      ),
    Positioned(
      left: 0,
      right: 0,
      top: 59,
      child: Center(child: Text(title, style: inter(size: 20))),
    ),
  ];
}

/// Kartu "Points kamu" + avatar bulat. [avatarColor]: kuning (Reward) /
/// hijau (Katalog Reward).
List<Widget> buildRewardPointsCard({
  required int points,
  required Color avatarColor,
}) {
  return [
    Positioned(
      left: 27,
      top: 112,
      width: 359,
      height: 110,
      child: Container(
        decoration: whiteCard(),
        child: Stack(
          children: [
            Positioned(
              left: 15,
              top: 13,
              child: Text('Points kamu',
                  style: inter(size: 14, color: const Color(0xFF555553))),
            ),
            Positioned(
              left: 15,
              top: 31,
              child: Text(formatPoints(points),
                  style: inter(size: 40, weight: FontWeight.w500, height: 1.2)),
            ),
            Positioned(
              left: 15,
              top: 81,
              child: Text('Point berkurang otomatis saat tukar voucher',
                  style: inter(size: 10)),
            ),
          ],
        ),
      ),
    ),
    Positioned(
      left: 293,
      top: 130,
      width: 77,
      height: 77,
      child: Container(
        decoration: BoxDecoration(
          color: avatarColor,
          shape: BoxShape.circle,
          boxShadow: kFieldShadow,
        ),
        child: ClipOval(
          child: Stack(
            children: [
              Positioned(
                left: -2.5,
                top: -9,
                width: 83,
                child: Image.asset('assets/images/avatar.png'),
              ),
            ],
          ),
        ),
      ),
    ),
  ];
}

// ---------------------------------------------------------------------------
// Ikon reward (diskon / voucher / gratis)
// ---------------------------------------------------------------------------

class _SealPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final path = Path();
    const steps = 160;
    for (var i = 0; i <= steps; i++) {
      final t = 2 * math.pi * i / steps;
      final rr = r * (0.91 + 0.09 * math.cos(8 * t));
      final p = Offset(c.dx + rr * math.cos(t), c.dy + rr * math.sin(t));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = AppColors.green);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class TicketPainter extends CustomPainter {
  const TicketPainter({
    required this.color,
    this.radius = 12,
    this.notchR = 7.5,
    this.notchY,
    this.shadow = true,
    this.shadowColor = const Color(0x40000000),
  });

  final Color color;
  final double radius;
  final double notchR;

  /// Posisi tengah lekukan (default: tengah tinggi).
  final double? notchY;
  final bool shadow;
  final Color shadowColor;

  Path _path(Size size) {
    final body = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, Radius.circular(radius)));
    final y = notchY ?? size.height / 2;
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: notchR))
      ..addOval(Rect.fromCircle(center: Offset(size.width, y), radius: notchR));
    return Path.combine(PathOperation.difference, body, holes);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _path(size);
    if (shadow) {
      canvas.drawPath(
        path.shift(const Offset(0, 3)),
        Paint()
          ..color = shadowColor
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant TicketPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.notchR != notchR ||
      old.notchY != notchY ||
      old.shadow != shadow;
}

/// Ikon kecil jenis reward. [size] = ukuran ikon "diskon" (bulat bergerigi);
/// ikon lain menyesuaikan.
class RewardIcon extends StatelessWidget {
  const RewardIcon({super.key, required this.type, required this.size});

  final RewardType type;
  final double size;

  TextStyle _glyph(double s) =>
      inter(size: s, weight: FontWeight.w800, color: Colors.white, height: 1);

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case RewardType.discount:
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _SealPainter(),
            child: Center(child: Text('%', style: _glyph(size * 0.52))),
          ),
        );
      case RewardType.voucher:
        final w = size * 0.95;
        final h = size * 0.76;
        return SizedBox(
          width: w,
          height: h,
          child: CustomPaint(
            painter: TicketPainter(
              color: AppColors.green,
              radius: h * 0.14,
              notchR: h * 0.16,
              shadow: false,
            ),
            child: Center(child: Text('%', style: _glyph(h * 0.62))),
          ),
        );
      case RewardType.free:
        final s = size * 0.82;
        return Container(
          width: s,
          height: s,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.green,
            borderRadius: BorderRadius.circular(s * 0.16),
          ),
          child: Text('FREE', style: _glyph(s * 0.3)),
        );
    }
  }
}

// ---------------------------------------------------------------------------
// Garis putus-putus
// ---------------------------------------------------------------------------

class DashedLinePainter extends CustomPainter {
  const DashedLinePainter({
    required this.color,
    this.vertical = false,
    this.dash = 6,
    this.gap = 4,
    this.thickness = 1,
  });

  final Color color;
  final bool vertical;
  final double dash;
  final double gap;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke;
    final total = vertical ? size.height : size.width;
    var pos = 0.0;
    while (pos < total) {
      final end = math.min(pos + dash, total);
      if (vertical) {
        canvas.drawLine(Offset(size.width / 2, pos), Offset(size.width / 2, end), paint);
      } else {
        canvas.drawLine(Offset(pos, size.height / 2), Offset(end, size.height / 2), paint);
      }
      pos += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant DashedLinePainter old) =>
      old.color != color || old.dash != dash || old.gap != gap;
}

// ---------------------------------------------------------------------------
// Voucher berwarna (hijau / kuning) dengan lekukan + garis putus-putus
// ---------------------------------------------------------------------------

class TicketStyle {
  const TicketStyle({
    required this.w,
    required this.h,
    required this.nameSize,
    required this.nameTop,
    required this.sdSize,
    required this.sdTop,
    required this.labelSize,
    required this.labelTop,
    required this.valueSize,
    required this.valueTop,
    required this.dashY,
    required this.notchR,
    required this.dashThickness,
  });

  final double w;
  final double h;
  final double nameSize;
  final double nameTop;
  final double sdSize;
  final double sdTop;
  final double labelSize;
  final double labelTop;
  final double valueSize;
  final double valueTop;
  final double dashY;
  final double notchR;
  final double dashThickness;

  /// Voucher di daftar "Voucher Aktif" (149 x 166).
  static const small = TicketStyle(
    w: 149,
    h: 166,
    nameSize: 12,
    nameTop: 14,
    sdSize: 8,
    sdTop: 31,
    labelSize: 10,
    labelTop: 55,
    valueSize: 42,
    valueTop: 66,
    dashY: 122,
    notchR: 7.5,
    dashThickness: 1,
  );

  /// Voucher di halaman Penukaran Voucher (179 x 213).
  static const large = TicketStyle(
    w: 179,
    h: 213,
    nameSize: 16,
    nameTop: 13,
    sdSize: 10,
    sdTop: 34.5,
    labelSize: 12,
    labelTop: 67,
    valueSize: 52,
    valueTop: 80,
    dashY: 158,
    notchR: 9,
    dashThickness: 1.6,
  );
}

class VoucherTicket extends StatelessWidget {
  const VoucherTicket({
    super.key,
    required this.reward,
    required this.color,
    this.style = TicketStyle.small,
    this.onPakai,
    this.code,
  });

  final Reward reward;
  final Color color;
  final TicketStyle style;

  /// Kalau diisi: tampil tombol "Pakai" kecil di bawah.
  final VoidCallback? onPakai;

  /// Kalau diisi: tampil kode voucher (pill putih) di bawah.
  final String? code;

  @override
  Widget build(BuildContext context) {
    final s = style;
    return SizedBox(
      width: s.w,
      height: s.h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: TicketPainter(
                color: color,
                notchY: s.dashY,
                notchR: s.notchR,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: s.nameTop,
            child: Text(
              reward.outlet,
              textAlign: TextAlign.center,
              style: inter(size: s.nameSize, color: Colors.black),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: s.sdTop,
            child: Text(
              formatValidUntilShort(reward.voucherUntil),
              textAlign: TextAlign.center,
              style: inter(size: s.sdSize, color: const Color(0x99333331)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: s.labelTop,
            child: Text(
              reward.ticketLabel,
              textAlign: TextAlign.center,
              style: inter(size: s.labelSize, color: Colors.black),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: s.valueTop,
            child: Text(
              reward.ticketValue,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.visible,
              style: inter(
                      size: reward.ticketValue.length > 4
                          ? s.valueSize * 0.62
                          : s.valueSize,
                      color: Colors.black,
                      height: 1.0)
                  .copyWith(letterSpacing: -s.valueSize * 0.1),
            ),
          ),
          Positioned(
            left: s.notchR + 2,
            right: s.notchR + 2,
            top: s.dashY - s.dashThickness / 2,
            height: s.dashThickness,
            child: CustomPaint(
              painter: DashedLinePainter(
                color: const Color(0xCC333331),
                thickness: s.dashThickness,
                dash: s.dashThickness > 1 ? 8 : 6,
                gap: s.dashThickness > 1 ? 6 : 4,
              ),
            ),
          ),
          if (onPakai != null)
            Positioned(
              left: (s.w - 50) / 2,
              top: 135,
              width: 50,
              height: 19,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onPakai,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x40000000),
                          blurRadius: 3,
                          offset: Offset(0, 2)),
                    ],
                  ),
                  child: Text('Pakai', style: inter(size: 12, color: color)),
                ),
              ),
            ),
          if (code != null)
            Positioned(
              left: (s.w - 106) / 2,
              top: 174,
              width: 106,
              height: 25,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 3,
                        offset: Offset(0, 2)),
                  ],
                ),
                child: Text(code!, style: inter(size: 12)),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu reward kecil (halaman Reward) & besar (Katalog Reward)
// ---------------------------------------------------------------------------

BoxDecoration _rewardCardDecoration(double radius) => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 2)),
      ],
    );

/// "Reward untuk kamu" (108 x 116).
class RewardMiniCard extends StatelessWidget {
  const RewardMiniCard({super.key, required this.reward, required this.onTap});

  final Reward reward;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: _rewardCardDecoration(10),
        child: Stack(
          children: [
            Positioned(
              left: 10,
              top: 11,
              child: RewardIcon(type: reward.type, size: 20),
            ),
            Positioned(
              left: 10,
              right: 4,
              top: 44.5,
              child: Text(reward.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(size: 11.5)),
            ),
            Positioned(
              left: 10,
              right: 4,
              top: 60.5,
              child: Text(reward.outlet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(size: 8, color: kRewardGray)),
            ),
            Positioned(
              left: 10,
              top: 93,
              width: 16,
              child: Image.asset('assets/images/coin.png'),
            ),
            Positioned(
              left: 30,
              top: 92,
              child: Text('${formatPoints(reward.cost)} poin',
                  style: inter(size: 12)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu di Katalog Reward (161 x 190) dengan tombol "Tukar".
class RewardGridCard extends StatelessWidget {
  const RewardGridCard({super.key, required this.reward, required this.onTap});

  final Reward reward;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: _rewardCardDecoration(10),
        child: Stack(
          children: [
            Positioned(
              left: 14,
              top: 15,
              child: RewardIcon(type: reward.type, size: 28),
            ),
            Positioned(
              left: 14,
              right: 6,
              top: 61,
              child: Text(reward.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(size: 15.5)),
            ),
            Positioned(
              left: 14,
              right: 6,
              top: 83,
              child: Text(reward.outlet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(size: 12, color: const Color(0xFF666666))),
            ),
            Positioned(
              left: 14,
              top: 111,
              width: 19,
              child: Image.asset('assets/images/coin.png'),
            ),
            Positioned(
              left: 38,
              top: 114,
              child: Text('${formatPoints(reward.cost)} poin',
                  style: inter(size: 12)),
            ),
            Positioned(
              left: 14,
              right: 14,
              top: 151,
              height: 24,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x40000000),
                        blurRadius: 3,
                        offset: Offset(0, 2)),
                  ],
                ),
                child: Text('Tukar', style: inter(size: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tombol pil hijau / putih (Detail Reward & Penukaran Voucher)
// ---------------------------------------------------------------------------

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.green = true,
  });

  final String label;
  final VoidCallback onPressed;
  final bool green;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: green
            ? kButtonShadow
            : const [
                BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 5,
                    offset: Offset(0, 2)),
              ],
      ),
      child: Material(
        color: green ? AppColors.green : const Color(0xE6FFFFFF),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: green
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFEFEFEF), width: 1),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: Center(
            child: Text(label,
                style: inter(size: 16, weight: FontWeight.w600)),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ikon hati merah bergaris (logo di kartu detail)
// ---------------------------------------------------------------------------

class _HeartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final hh = size.height * 0.84;
    const red = Color(0xFFB62025);

    final heart = Path()
      ..moveTo(w * 0.5, hh * 0.22)
      ..cubicTo(w * 0.5, hh * 0.0, w * 0.0, hh * 0.0, w * 0.0, hh * 0.33)
      ..cubicTo(w * 0.0, hh * 0.62, w * 0.38, hh * 0.82, w * 0.5, hh)
      ..cubicTo(w * 0.62, hh * 0.82, w * 1.0, hh * 0.62, w * 1.0, hh * 0.33)
      ..cubicTo(w * 1.0, hh * 0.0, w * 0.5, hh * 0.0, w * 0.5, hh * 0.22)
      ..close();

    canvas.drawPath(heart, Paint()..color = red);

    // Garis-garis putih diagonal di dalam hati.
    canvas.save();
    canvas.clipPath(heart.shift(Offset.zero));
    final stripe = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    for (var x = -hh; x < w + hh; x += 4.6) {
      canvas.drawLine(Offset(x, 0), Offset(x + hh, hh), stripe);
    }
    canvas.restore();

    // Garis luar merah supaya tepinya tegas.
    canvas.drawPath(
      heart,
      Paint()
        ..color = red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // Tetesan di bawah.
    canvas.drawLine(
      Offset(w * 0.47, hh * 0.9),
      Offset(w * 0.47, size.height - 1.5),
      Paint()
        ..color = red
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class HeartLogo extends StatelessWidget {
  const HeartLogo({super.key, this.width = 53, this.height = 57});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: _HeartPainter()),
      );
}

// ---------------------------------------------------------------------------
// Kartu putih di halaman Detail Reward (343 x 115)
// ---------------------------------------------------------------------------

class RewardDetailTicket extends StatelessWidget {
  const RewardDetailTicket({super.key, required this.reward});

  final Reward reward;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 343,
      height: 115,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: const TicketPainter(
                color: Colors.white,
                radius: 12,
                notchR: 12.5,
                shadowColor: Color(0x33000000),
              ),
            ),
          ),
          const Positioned(left: 31, top: 29, child: HeartLogo()),
          Positioned(
            left: 99,
            top: 13,
            width: 3,
            height: 92,
            child: CustomPaint(
              painter: const DashedLinePainter(
                color: Color(0xFF666666),
                vertical: true,
                dash: 6,
                gap: 6,
                thickness: 2,
              ),
            ),
          ),
          Positioned(
            left: 112,
            right: 10,
            top: 26.5,
            child: Text(reward.ticketTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(size: 14, weight: FontWeight.w600)),
          ),
          Positioned(
            left: 112,
            top: 46,
            child: Text(reward.outlet, style: inter(size: 12)),
          ),
          Positioned(
            left: 112,
            top: 71,
            child: PointsPill(cost: reward.cost, width: 71),
          ),
        ],
      ),
    );
  }
}

/// Pill hijau "500 Poin" dengan garis tepi hijau tua.
class PointsPill extends StatelessWidget {
  const PointsPill({super.key, required this.cost, this.width = 71});

  final int cost;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 19,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.green,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: const Color(0xFF72975E), width: 1),
        boxShadow: const [
          BoxShadow(
              color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 2)),
        ],
      ),
      child: Text('${formatPoints(cost)} Poin', style: inter(size: 12)),
    );
  }
}

// ---------------------------------------------------------------------------
// Ilustrasi di kartu "Katalog Reward" & "Voucher Saya" (136 x 125)
// ---------------------------------------------------------------------------

void _paintText(Canvas canvas, String text, Offset offset, TextStyle style) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, offset);
}

class _CatalogArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(48, 60);
    // Miringkan buku seperti pada desain.
    canvas.transform(Float64List.fromList(<double>[
      1, -0.16, 0, 0, //
      0.53, 1, 0, 0, //
      0, 0, 1, 0, //
      0, 0, 0, 1,
    ]));

    // Halaman (tepi bawah)
    canvas.drawRect(
        const Rect.fromLTWH(3, 108, 62, 12), Paint()..color = const Color(0xFFF3F1E8));
    // Sampul
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 65, 112), const Radius.circular(3)),
      Paint()..color = const Color(0xFF67B984),
    );
    // Punggung buku (lebih gelap)
    canvas.drawRect(
        const Rect.fromLTWH(0, 0, 5, 112), Paint()..color = const Color(0xFF4F9E6C));

    _paintText(
      canvas,
      'CATALOG',
      const Offset(8, 6),
      inter(
          size: 11,
          weight: FontWeight.w900,
          color: Colors.white,
          height: 1.0),
    );

    // Panel putih + bentuk warna-warni
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(9, 26, 50, 62), const Radius.circular(3)),
      Paint()..color = const Color(0xFFE6F4EC),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(30, 31, 22, 19), const Radius.circular(3)),
      Paint()..color = const Color(0xFFE5484D),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(13, 44, 27, 38), const Radius.circular(3)),
      Paint()..color = const Color(0xFFF4A517),
    );
    canvas.drawCircle(
        const Offset(46, 66), 8.5, Paint()..color = const Color(0xFF9B6BBE));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VoucherArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(42, 72);
    canvas.rotate(-0.12);

    // Kertas di belakang
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(6, -9, 130, 56), const Radius.circular(4)),
      Paint()..color = const Color(0xFFE3F1D9),
    );
    // Voucher utama
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 140, 60), const Radius.circular(4)),
      Paint()..color = const Color(0xFFA9D894),
    );
    final edge = Paint()..color = const Color(0xFF86C474);
    canvas.drawRect(const Rect.fromLTWH(3, 3, 134, 2), edge);
    canvas.drawRect(const Rect.fromLTWH(3, 55, 134, 2), edge);

    // Garis perforasi bergelombang
    final wave = Path()..moveTo(34, 6);
    for (var y = 6.0; y < 54; y += 6) {
      wave.relativeLineTo(3, 3);
      wave.relativeLineTo(-3, 3);
    }
    canvas.drawPath(
      wave,
      Paint()
        ..color = const Color(0xFF5E9F4F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    _paintText(
      canvas,
      '%',
      const Offset(9, 15),
      inter(
          size: 22,
          weight: FontWeight.w800,
          color: const Color(0xFFE2534F),
          height: 1.0),
    );

    // Label krem "voucher"
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(44, 9, 100, 24), const Radius.circular(5)),
      Paint()..color = const Color(0xFFF9E3C8),
    );
    _paintText(
      canvas,
      'voucher',
      const Offset(54, 13),
      inter(
          size: 13,
          weight: FontWeight.w700,
          color: const Color(0xFF4E7F45),
          height: 1.0),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(44, 38, 52, 5), const Radius.circular(2)),
      Paint()..color = const Color(0xFF4E8F3E),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(44, 46, 96, 4), const Radius.circular(2)),
      Paint()..color = const Color(0xFFF4A23A),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kartu kuning besar ("Katalog Reward" / "Voucher Saya") di halaman Reward.
class RewardHubCard extends StatelessWidget {
  const RewardHubCard({
    super.key,
    required this.label,
    required this.subtitle,
    required this.catalogArt,
    required this.onTap,
  });

  final String label;
  final String subtitle;

  /// true = gambar buku katalog, false = gambar tumpukan voucher.
  final bool catalogArt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.yellow,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
                color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter:
                      catalogArt ? _CatalogArtPainter() : _VoucherArtPainter(),
                ),
              ),
              Positioned(
                left: 11,
                top: 12,
                child: Container(
                  height: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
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
                  child: Text(label,
                      style: inter(size: 12, weight: FontWeight.w600)),
                ),
              ),
              Positioned(
                left: 17,
                top: 35,
                child: Text(subtitle,
                    style: inter(size: 14, color: const Color(0xFF6C6C6A))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
