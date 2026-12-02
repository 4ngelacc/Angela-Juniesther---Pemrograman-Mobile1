import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/onboarding_service.dart';
import '../widgets/tuurn_graphics.dart';
import 'login_page.dart';
import 'onboarding_page.dart';

/// Splash: gradasi hijau-kuning yang hidup, logo Tuurn muncul membal di dalam
/// lingkaran putih dengan riak gelombang, huruf TUURN naik satu per satu,
/// partikel (daun, kilau, gelembung) melayang, lalu progress bar penuh dan
/// pindah ke Onboarding (atau langsung Login kalau onboarding sudah pernah
/// dilihat).
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _loop;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _particles = _Particle.generate(28);
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _intro.forward().whenComplete(_next);
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final seen = await OnboardingService.isSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      fadeRoute<void>(seen ? const LoginPage() : const OnboardingPage()),
    );
  }

  /// Nilai 0..1 dari animasi intro pada rentang [begin, end].
  double _t(double begin, double end, [Curve curve = Curves.linear]) {
    final v = ((_intro.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(v.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    const word = 'TUURN';

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        builder: (context, _) {
          final loop = _loop.value;
          final badge = _t(0.0, 0.38, Curves.elasticOut);
          final logoIn = _t(0.12, 0.45, Curves.easeOutBack);
          final rippleIn = _t(0.22, 0.45);
          final tag = _t(0.64, 0.88, Curves.easeOut);
          final progress = _t(0.06, 0.96, Curves.easeInOut);
          final bob = math.sin(loop * 2 * math.pi) * 7;

          return Stack(
            fit: StackFit.expand,
            children: [
              // Gradasi dasar hijau -> kuning
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(AppColors.link, AppColors.brandGreen, 0.55)!,
                      AppColors.brandGreen,
                      AppColors.yellow,
                    ],
                    stops: const [0, 0.45, 1],
                  ),
                ),
              ),
              // Blob bergerak + partikel melayang
              CustomPaint(painter: _BackdropPainter(loop, _particles)),

              SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 5),
                    SizedBox(
                      width: 340,
                      height: 340,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(340, 340),
                            painter: _RipplePainter(loop, rippleIn),
                          ),
                          Transform.translate(
                            offset: Offset(0, bob),
                            child: Transform.scale(
                              scale: badge,
                              child: Container(
                                width: 176,
                                height: 176,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.link
                                          .withValues(alpha: 0.35),
                                      blurRadius: 32,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: Opacity(
                                  opacity: logoIn.clamp(0.0, 1.0).toDouble(),
                                  child: Transform.scale(
                                    scale: logoIn,
                                    child: const TuurnLogo(width: 78),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // TUURN: huruf naik satu per satu
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < word.length; i++)
                          _letter(word[i], _t(0.30 + i * 0.06, 0.52 + i * 0.06,
                              Curves.easeOutBack)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Opacity(
                      opacity: tag,
                      child: Transform.translate(
                        offset: Offset(0, (1 - tag) * 14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: kFieldShadow,
                          ),
                          child: Text(
                            'Bawa wadah sendiri, raih poinnya',
                            style: inter(size: 14, weight: FontWeight.w500),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(flex: 5),
                    // Progress bar
                    Container(
                      width: 150,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: progress,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 56),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _letter(String ch, double t) {
    return Opacity(
      opacity: t.clamp(0.0, 1.0).toDouble(),
      child: Transform.translate(
        offset: Offset(0, (1 - t) * 34),
        child: Text(
          ch,
          style: inter(size: 54, weight: FontWeight.w800, color: Colors.white)
              .copyWith(
            letterSpacing: 2,
            shadows: [
              Shadow(
                color: AppColors.link.withValues(alpha: 0.45),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Partikel & latar
// ---------------------------------------------------------------------------

class _Particle {
  const _Particle({
    required this.x,
    required this.y0,
    required this.speed,
    required this.size,
    required this.kind,
    required this.color,
    required this.sway,
    required this.phase,
  });

  final double x; // 0..1 dari lebar layar
  final double y0; // posisi awal 0..1
  final int speed; // integer supaya loop mulus
  final double size;
  final int kind; // 0 bulat, 1 cincin, 2 kilau, 3 daun
  final Color color;
  final int sway; // integer supaya loop mulus
  final double phase;

  static List<_Particle> generate(int n) {
    final r = math.Random(7);
    final colors = <Color>[
      Colors.white,
      Colors.white,
      AppColors.yellow,
      AppColors.link,
      AppColors.brandGreen,
    ];
    return List.generate(n, (i) {
      return _Particle(
        x: r.nextDouble(),
        y0: r.nextDouble(),
        speed: 1 + r.nextInt(2),
        size: 3 + r.nextDouble() * 7,
        kind: r.nextInt(4),
        color: colors[r.nextInt(colors.length)],
        sway: 1 + r.nextInt(2),
        phase: r.nextDouble() * 2 * math.pi,
      );
    });
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.t, this.particles);

  final double t;
  final List<_Particle> particles;

  void _blob(Canvas canvas, Offset c, double r, Color col) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [col, col.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  Path _star(double r) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final rad = i.isEven ? r : r * 0.28;
      final ang = math.pi / 4 * i - math.pi / 2;
      final pt = Offset(rad * math.cos(ang), rad * math.sin(ang));
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path..close();
  }

  Path _leaf(double s) {
    return Path()
      ..moveTo(-s, 0)
      ..quadraticBezierTo(0, -s * 0.8, s, 0)
      ..quadraticBezierTo(0, s * 0.8, -s, 0)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final a = 2 * math.pi * t;

    _blob(canvas, Offset(w * 0.9 + math.sin(a) * 24, h * 0.10 + math.cos(a) * 18),
        w * 0.75, AppColors.yellow.withValues(alpha: 0.65));
    _blob(canvas, Offset(w * 0.05 + math.cos(a) * 20, h * 0.50 + math.sin(a) * 26),
        w * 0.6, Colors.white.withValues(alpha: 0.40));
    _blob(canvas, Offset(w * 0.80 + math.sin(2 * a) * 16, h * 0.95 + math.cos(a) * 16),
        w * 0.8, AppColors.yellow.withValues(alpha: 0.55));
    _blob(canvas, Offset(w * 0.10 + math.sin(a) * 10, h * 0.02),
        w * 0.5, AppColors.link.withValues(alpha: 0.25));

    for (final p in particles) {
      final frac = (p.y0 + t * p.speed) % 1.0;
      final y = h + 30 - frac * (h + 60);
      final x = p.x * w + math.sin(2 * math.pi * (t * p.sway) + p.phase) * 14;
      final fade = math.min(1.0, math.max(0.0, math.sin(math.pi * frac)));
      final paint = Paint()..color = p.color.withValues(alpha: 0.8 * fade);

      switch (p.kind) {
        case 0:
          canvas.drawCircle(Offset(x, y), p.size * 0.7, paint);
        case 1:
          canvas.drawCircle(
            Offset(x, y),
            p.size,
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        case 2:
          canvas.save();
          canvas.translate(x, y);
          canvas.drawPath(_star(p.size * 1.3), paint);
          canvas.restore();
        default:
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(p.phase + a * p.sway);
          canvas.drawPath(_leaf(p.size * 1.5), paint);
          canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => old.t != t;
}

/// Riak gelombang yang memancar dari lingkaran logo.
class _RipplePainter extends CustomPainter {
  _RipplePainter(this.t, this.appear);

  final double t;
  final double appear;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final p = (t * 3 + i / 3) % 1.0;
      final e = Curves.easeOut.transform(p);
      final r = 92 + 78 * e;
      final alpha = (1 - p) * 0.5 * appear;
      canvas.drawCircle(
        c,
        r,
        Paint()..color = Colors.white.withValues(alpha: alpha * 0.25),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - p) + 0.5
          ..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter old) =>
      old.t != t || old.appear != appear;
}
