import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../services/onboarding_service.dart';
import '../widgets/glow_background.dart';
import 'login_page.dart';

/// Transisi halus (fade + sedikit zoom) antar halaman awal.
Route<T> fadeRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 600),
    pageBuilder: (context, animation, secondary) => page,
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _PageData {
  const _PageData(this.title, this.body);

  final String title;
  final String body;
}

/// Onboarding 3 halaman: Bawa Wadah Sendiri, Scan & Klaim Poin,
/// Tukar Poin dengan Voucher. Setelah selesai / dilewati -> Login.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage>
    with SingleTickerProviderStateMixin {
  static const List<_PageData> _pages = [
    _PageData(
      'Bawa Wadah Sendiri',
      'Kurangi sampah plastik sekali pakai dan dapatkan diskon di merchant partner.',
    ),
    _PageData(
      'Scan & Klaim Poin',
      'Scan QR Code di kasir merchant untuk klaim poin secara instan.',
    ),
    _PageData(
      'Tukar Poin dengan Voucher',
      'Tukarkan poin dengan voucher diskon merchant partner. Poin otomatis berkurang saat menukar.',
    ),
  ];

  final PageController _controller = PageController();
  late final AnimationController _float;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _float.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _pages.length - 1;

  void _next() {
    HapticFeedback.selectionClick();
    if (_isLast) {
      _finish();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _finish() async {
    await OnboardingService.markSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeRoute<void>(const LoginPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: GlowBackground(
        glows: GlowPresets.login,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 12, 0),
                child: Row(
                  children: [
                    Text(
                      'TUURN',
                      style: inter(
                        size: 18,
                        weight: FontWeight.w800,
                        color: AppColors.brandGreen,
                      ).copyWith(letterSpacing: 1.5),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _finish,
                      child: Text(
                        'Lewati',
                        style: inter(
                          size: 14,
                          weight: FontWeight.w500,
                          color: AppColors.dark.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => _OnboardPage(
                    data: _pages[i],
                    index: i,
                    controller: _controller,
                    float: _float,
                  ),
                ),
              ),
              _Dots(controller: _controller, count: _pages.length),
              const SizedBox(height: 26),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: _NextButton(
                  label: _isLast ? 'Mulai Sekarang' : 'Lanjut',
                  isLast: _isLast,
                  onTap: _next,
                ),
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Satu halaman (ilustrasi + teks) dengan efek geser (parallax) halus
// ---------------------------------------------------------------------------

class _OnboardPage extends StatelessWidget {
  const _OnboardPage({
    required this.data,
    required this.index,
    required this.controller,
    required this.float,
  });

  final _PageData data;
  final int index;
  final PageController controller;
  final Animation<double> float;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        var delta = 0.0;
        if (controller.hasClients && controller.position.haveDimensions) {
          delta = (controller.page ?? index.toDouble()) - index;
        }
        final d = delta.abs().clamp(0.0, 1.0).toDouble();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Expanded(
                child: Transform.translate(
                  offset: Offset(-delta * 70, 0),
                  child: Transform.scale(
                    scale: 1 - 0.1 * d,
                    child: Opacity(
                      opacity: 1 - d,
                      child: _Illustration(kind: index, float: float),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Transform.translate(
                offset: Offset(-delta * 30, 0),
                child: Opacity(
                  opacity: 1 - d,
                  child: Column(
                    children: [
                      Text(
                        data.title,
                        textAlign: TextAlign.center,
                        style: inter(size: 26, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 70,
                        child: Text(
                          data.body,
                          textAlign: TextAlign.center,
                          style: inter(
                            size: 14,
                            color: const Color(0xFF555553),
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Indikator titik (melebar halus mengikuti geseran)
// ---------------------------------------------------------------------------

class _Dots extends StatelessWidget {
  const _Dots({required this.controller, required this.count});

  final PageController controller;
  final int count;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        var page = 0.0;
        if (controller.hasClients && controller.position.haveDimensions) {
          page = controller.page ?? 0.0;
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              Builder(builder: (context) {
                final near = (1 - (page - i).abs()).clamp(0.0, 1.0).toDouble();
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 8 + 22 * near,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Color.lerp(
                        AppColors.checkboxOff, AppColors.brandGreen, near),
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Tombol Lanjut -> Mulai Sekarang
// ---------------------------------------------------------------------------

class _NextButton extends StatefulWidget {
  const _NextButton({
    required this.label,
    required this.isLast,
    required this.onTap,
  });

  final String label;
  final bool isLast;
  final VoidCallback onTap;

  @override
  State<_NextButton> createState() => _NextButtonState();
}

class _NextButtonState extends State<_NextButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: 56,
          decoration: BoxDecoration(
            color: widget.isLast ? AppColors.brandGreen : AppColors.yellow,
            borderRadius: BorderRadius.circular(28),
            boxShadow: kButtonShadow,
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.4),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Text(
                    widget.label,
                    key: ValueKey(widget.label),
                    style: inter(size: 20, weight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded,
                    size: 22, color: AppColors.dark),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ilustrasi (dibuat dari aset + bentuk bawaan, sesuai palet aplikasi)
// ---------------------------------------------------------------------------

class _Illustration extends StatelessWidget {
  const _Illustration({required this.kind, required this.float});

  final int kind;
  final Animation<double> float;

  static const List<List<Color>> _gradients = [
    [Color(0xFFFFF6D6), Color(0xFFFFDF8A)],
    [Color(0xFFEFFCEA), AppColors.brandGreen],
    [Color(0xFFFFF6D6), Color(0xFFC9EDB0)],
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final s = math.min(c.maxWidth, c.maxHeight);
        return Center(
          child: SizedBox(
            width: s,
            height: s,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _gradients[kind],
                ),
                borderRadius: BorderRadius.circular(36),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.9),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.link.withValues(alpha: 0.18),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(34),
                child: AnimatedBuilder(
                  animation: float,
                  builder: (context, _) {
                    final f = Curves.easeInOut.transform(float.value);
                    final b = (f - 0.5) * 2; // -1..1
                    return Stack(
                      children: switch (kind) {
                        0 => _cup(s, b),
                        1 => _scan(s, b, f),
                        _ => _voucher(s, b, f),
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _dots(double s) => [
        for (final d in const [
          [0.12, 0.58, 0.035],
          [0.86, 0.22, 0.03],
          [0.78, 0.80, 0.025],
          [0.28, 0.88, 0.02],
        ])
          Positioned(
            left: s * d[0],
            top: s * d[1],
            child: Container(
              width: s * d[2] * 2,
              height: s * d[2] * 2,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                shape: BoxShape.circle,
              ),
            ),
          ),
      ];

  // 1. Bawa Wadah Sendiri
  List<Widget> _cup(double s, double b) => [
        Positioned(
          left: s * 0.19,
          top: s * 0.19,
          width: s * 0.62,
          height: s * 0.62,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              shape: BoxShape.circle,
            ),
          ),
        ),
        ..._dots(s),
        Positioned(
          left: 0,
          right: 0,
          top: s * 0.2 + b * s * 0.015,
          child: Center(
            child: Transform.rotate(
              angle: b * 0.05,
              child: Image.asset('assets/images/cup.png', height: s * 0.52),
            ),
          ),
        ),
        Positioned(
          left: s * 0.60,
          top: s * 0.62 - b * s * 0.012,
          child: Image.asset('assets/images/plant.png', height: s * 0.24),
        ),
        Positioned(
          left: s * 0.07,
          top: s * 0.11 + b * s * 0.012,
          child: const _Chip(
            icon: Icons.eco_rounded,
            text: '-1 plastik',
            color: AppColors.link,
          ),
        ),
        Positioned(
          right: s * 0.07,
          top: s * 0.72 - b * s * 0.012,
          child: const _Chip(
            icon: Icons.stars_rounded,
            text: '+25 poin',
            color: Color(0xFFE0A526),
          ),
        ),
      ];

  // 2. Scan & Klaim Poin
  List<Widget> _scan(double s, double b, double f) {
    final pw = s * 0.46;
    final ph = s * 0.68;
    final left = (s - pw) / 2;
    final top = s * 0.14 + b * s * 0.01;
    final sq = pw * 0.72;
    final sqLeft = pw * 0.14;
    final sqTop = ph * 0.2;

    return [
      ..._dots(s),
      Positioned(
        left: left,
        top: top,
        width: pw,
        height: ph,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(pw * 0.16),
            boxShadow: [
              BoxShadow(
                color: AppColors.link.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: ph * 0.035,
                left: pw * 0.36,
                right: pw * 0.36,
                height: 5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDEDED),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Positioned(
                left: sqLeft,
                top: sqTop,
                width: sq,
                height: sq,
                child: CustomPaint(painter: _FramePainter()),
              ),
              Positioned(
                left: sqLeft + sq * 0.2,
                top: sqTop + sq * 0.2,
                width: sq * 0.6,
                height: sq * 0.6,
                child: Image.asset(
                  'assets/images/ic_qr.png',
                  color: AppColors.dark,
                  fit: BoxFit.contain,
                ),
              ),
              // Garis scan bergerak naik-turun
              Positioned(
                left: sqLeft,
                width: sq,
                top: sqTop + sq * (0.04 + 0.88 * f),
                height: 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.yellow.withValues(alpha: 0.9),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: pw * 0.2,
                right: pw * 0.2,
                bottom: ph * 0.06,
                height: ph * 0.07,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.brandGreen,
                    borderRadius: BorderRadius.circular(ph * 0.035),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(
        left: left + pw * 0.72,
        top: top + ph * 0.62 - b * s * 0.02,
        child: Image.asset('assets/images/coin.png', width: s * 0.2),
      ),
      Positioned(
        left: s * 0.05,
        top: s * 0.64 + b * s * 0.012,
        child: const _Chip(
          icon: Icons.check_circle_rounded,
          text: 'Berhasil!',
          color: AppColors.link,
        ),
      ),
      Positioned(
        right: s * 0.1,
        top: s * 0.1,
        child: Transform.scale(
          scale: 0.8 + 0.4 * f,
          child: Icon(Icons.auto_awesome, color: AppColors.yellow, size: s * 0.08),
        ),
      ),
    ];
  }

  // 3. Tukar Poin dengan Voucher
  List<Widget> _voucher(double s, double b, double f) {
    final tw = s * 0.78;
    final th = s * 0.36;
    return [
      ..._dots(s),
      Positioned(
        left: (s - tw) / 2,
        top: s * 0.36 + b * s * 0.012,
        width: tw,
        height: th,
        child: Transform.rotate(angle: -0.09, child: const _Ticket()),
      ),
      Positioned(
        right: s * 0.07,
        top: s * 0.07 - b * s * 0.012,
        child: Image.asset('assets/images/medal.png', height: s * 0.27),
      ),
      Positioned(
        left: s * 0.08 + f * s * 0.04,
        top: s * 0.14 + b * s * 0.01,
        child: Transform.rotate(
          angle: b * 0.4,
          child: Image.asset('assets/images/coin.png', width: s * 0.17),
        ),
      ),
      Positioned(
        left: s * 0.34 - f * s * 0.03,
        top: s * 0.2 - b * s * 0.012,
        child: Transform.rotate(
          angle: -b * 0.5,
          child: Image.asset('assets/images/coin.png', width: s * 0.1),
        ),
      ),
      Positioned(
        left: s * 0.08,
        top: s * 0.80 + b * s * 0.01,
        child: const _Chip(
          icon: Icons.verified_rounded,
          text: 'Voucher aktif',
          color: AppColors.link,
        ),
      ),
      Positioned(
        right: s * 0.08,
        top: s * 0.80 - b * s * 0.01,
        child: const _Chip(
          icon: Icons.toll_rounded,
          text: '-250 poin',
          color: Color(0xFFE0A526),
        ),
      ),
    ];
  }
}

/// Pill putih kecil berikon (melayang di ilustrasi).
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 5),
          Text(text, style: inter(size: 12, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Sudut-sudut bingkai scan QR.
class _FramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.link
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final l = size.width * 0.24;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, l)
      ..lineTo(0, 0)
      ..lineTo(l, 0)
      ..moveTo(w - l, 0)
      ..lineTo(w, 0)
      ..lineTo(w, l)
      ..moveTo(w, h - l)
      ..lineTo(w, h)
      ..lineTo(w - l, h)
      ..moveTo(l, h)
      ..lineTo(0, h)
      ..lineTo(0, h - l);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tiket voucher dengan lekukan di garis sobekan.
class _Ticket extends StatelessWidget {
  const _Ticket();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final split = w * 0.36;
        return CustomPaint(
          painter: _TicketPainter(split),
          child: Stack(
            children: [
              Positioned(
                left: 6,
                width: split - 12,
                top: 0,
                bottom: 0,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '20%',
                      style: inter(size: h * 0.34, weight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: split + 14,
                right: 10,
                top: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Voucher Diskon',
                            style: inter(size: h * 0.17, weight: FontWeight.w700)),
                        SizedBox(height: h * 0.04),
                        Text('Semua minuman',
                            style: inter(
                                size: h * 0.13, color: AppColors.subtitle)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TicketPainter extends CustomPainter {
  _TicketPainter(this.split);

  final double split;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(20),
    );
    final notch = size.height * 0.09;
    var path = Path()..addRRect(rrect);
    path = Path.combine(
      PathOperation.difference,
      path,
      Path()..addOval(Rect.fromCircle(center: Offset(split, 0), radius: notch)),
    );
    path = Path.combine(
      PathOperation.difference,
      path,
      Path()
        ..addOval(
            Rect.fromCircle(center: Offset(split, size.height), radius: notch)),
    );

    canvas.drawShadow(path, AppColors.link, 6, true);
    canvas.drawPath(path, Paint()..color = Colors.white);

    canvas.save();
    canvas.clipPath(path);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, split, size.height),
      Paint()..color = AppColors.green,
    );
    canvas.restore();

    final dash = Paint()
      ..color = AppColors.checkboxOff
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var y = notch + 6; y < size.height - notch - 6; y += 10) {
      canvas.drawLine(Offset(split, y), Offset(split, y + 5), dash);
    }
  }

  @override
  bool shouldRepaint(covariant _TicketPainter old) => old.split != split;
}
