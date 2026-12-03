import 'dart:async';
import 'dart:math' as math; // [BARU]

import 'package:flutter/foundation.dart' show kDebugMode; // [BARU]
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/claim_service.dart';
import '../services/merchant_service.dart';
import '../widgets/plain_scaffold.dart';
import 'claim_result_page.dart';
import 'manual_code_page.dart';

/// Scan QR (halaman #1 dan #2).
///  - Pertama kali dipakai: tampil halaman izin kamera (Scan QR #2).
///  - Setelah diizinkan: kamera full screen (Scan QR #1).
///  - QR terdeteksi -> tekan tombol kuning -> Hasil Klaim
///    (hanya bila QR terdaftar di MerchantService).
///  - "Masukkan kode manual" -> halaman Kode Manual.
class ScanPage extends StatefulWidget {
  const ScanPage({super.key, required this.user});

  final AppUser user;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

enum _Stage { permission, camera }

class _ScanPageState extends State<ScanPage>
    with TickerProviderStateMixin {
  /// Sudah pernah menampilkan izin kamera di sesi ini.
  /// (Ganti dengan shared_preferences bila ingin diingat setelah app ditutup.)
  static bool _permissionAsked = false;

  late _Stage _stage;
  MobileScannerController? _controller;
  bool _processing = false;

  /// Isi QR yang sedang tertampil di kamera (null = belum ada).
  String? _detectedRaw;
  Timer? _clearTimer;

  // [BARU] Pesan error singkat di panel bawah (menggantikan snackbar).
  String? _notice;
  Timer? _noticeTimer;

  // Animasi garis scan & denyut tombol.
  late final AnimationController _scanAnim;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _scanAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _stage = _permissionAsked ? _Stage.camera : _Stage.permission;
    if (_stage == _Stage.camera) _createController();
  }

  void _createController() {
    _controller = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
      detectionSpeed: DetectionSpeed.normal,
    );
  }

  @override
  void dispose() {
    _clearTimer?.cancel();
    _noticeTimer?.cancel(); // [BARU]
    _scanAnim.dispose();
    _pulse.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _allowCamera() {
    _permissionAsked = true;
    _controller?.dispose();
    setState(() {
      _createController();
      _stage = _Stage.camera;
    });
  }

  Future<void> _openSettings() async {
    var opened = false;
    try {
      opened = await openAppSettings();
    } catch (_) {}
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Buka pengaturan perangkat / browser untuk mengizinkan kamera',
            ),
          ),
        );
    }
  }

  /// Dipanggil bila kamera menolak izin -> kembali ke halaman izin.
  void _backToPermission() {
    if (_stage == _Stage.permission) return;
    _controller?.dispose();
    _controller = null;
    setState(() => _stage = _Stage.permission);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Izin kamera ditolak. Tekan "Buka Pengaturan" untuk mengizinkan.',
          ),
        ),
      );
  }

  // [BARU] Tampilkan pesan error singkat selama 2,5 detik.
  void _showNotice(String message) {
    _noticeTimer?.cancel();
    setState(() => _notice = message);
    _noticeTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  /// Hanya mencatat QR yang terlihat, TIDAK langsung klaim.
  void _onDetect(BarcodeCapture capture) {
    if (_processing) return;
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .firstOrNull;
    if (raw == null) return;

    // Kalau 0,9 detik tidak terbaca lagi -> anggap QR sudah keluar dari kamera.
    _clearTimer?.cancel();
    _clearTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted && !_processing) setState(() => _detectedRaw = null);
    });

    if (_detectedRaw != raw) {
      HapticFeedback.selectionClick();
      setState(() => _detectedRaw = raw);
    }
  }

  /// Dipanggil saat tombol kuning ditekan.
  void _onCapture() {
    if (_processing) return;

    final raw = _detectedRaw;
    if (raw == null) {
      _showNotice('Belum ada QR Code terdeteksi');
      return;
    }

    final merchant = MerchantService.lookup(raw);
    if (merchant == null) {
      // Mode debug: tampilkan isi QR supaya mudah didaftarkan.
      final shown = raw.length > 40 ? '${raw.substring(0, 40)}...' : raw;
      _showNotice(
        kDebugMode
            ? 'QR Code tidak terdaftar\nIsi: $shown'
            : 'QR Code tidak terdaftar',
      );
      return;
    }

    setState(() => _processing = true);
    _controller?.stop();

    final item = ClaimService.instance.addClaim(
      widget.user,
      outlet: merchant.name,
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => ClaimResultPage(user: widget.user, item: item),
      ),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _stage == _Stage.permission
        ? _buildPermission(context)
        : _buildScanner(context);
  }

  // -------------------------------------------------------------------
  // Scan QR #2 : izin kamera (TIDAK BERUBAH)
  // -------------------------------------------------------------------
  Widget _buildPermission(BuildContext context) {
    return PlainScaffold(
      glows: ScanGlows.permission,
      children: [
        ...buildSimpleHeader(context: context, title: 'Scan QR'),
        Positioned(
          left: 161,
          top: 261,
          width: 86,
          height: 73,
          child: CustomPaint(painter: _CameraIconPainter()),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 361,
          child: Center(
            child: Text(
              'Izin Kamera Diperlukan',
              style: inter(size: 18, weight: FontWeight.w600),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 389,
          child: Text(
            'Tuurn butuh akses kamera untuk memindai QR\n'
            'Code Merchant. Kamera hanya dipakai saat\n'
            'fitur scan dibuka',
            textAlign: TextAlign.center,
            style: inter(size: 13, height: 16 / 13),
          ),
        ),
        Positioned(
          left: 54,
          top: 617,
          width: 304,
          height: 54,
          child: RectButton(label: 'Izinkan Kamera', onPressed: _allowCamera),
        ),
        Positioned(
          left: 54,
          top: 693,
          width: 304,
          height: 54,
          child: RectButton(
            label: 'Buka Pengaturan',
            yellow: false,
            onPressed: _openSettings,
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------
  // Scan QR #1 : kamera full screen  [TAMPILAN BARU]
  // -------------------------------------------------------------------
  Widget _buildScanner(BuildContext context) {
    final controller = _controller!;
    final detected = _detectedRaw != null;
    final padding = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(
          builder: (context, c) {
            // ---- Geometri: bingkai scan di tengah area kosong ----
            const barH = 64.0; // tinggi bar atas
            const panelH = 205.0; // tinggi panel bawah (tombol)
            final areaTop = padding.top + barH;
            final areaBottom = c.maxHeight - padding.bottom - panelH;
            final availH = math.max(0.0, areaBottom - areaTop);
            final side = math.max(
              120.0,
              math.min(260.0, math.min(c.maxWidth - 96, availH - 72)),
            );
            final frameTop = areaTop + math.max(0.0, (availH - 56 - side) / 2);
            final frame = Rect.fromLTWH(
              (c.maxWidth - side) / 2,
              frameTop,
              side,
              side,
            );

            // ---- Chip petunjuk / status / error di bawah bingkai ----
            final Widget chip;
            if (_notice != null) {
              chip = _Pill(
                key: const ValueKey('notice'),
                icon: Icons.error_outline_rounded,
                text: _notice!,
                background: const Color(0xE6D32F2F),
                foreground: Colors.white,
              );
            } else if (detected) {
              chip = const _Pill(
                key: ValueKey('ok'),
                icon: Icons.check_circle_rounded,
                text: 'QR Code terdeteksi',
                background: AppColors.brandGreen,
                foreground: AppColors.dark,
              );
            } else {
              chip = const _Pill(
                key: ValueKey('idle'),
                icon: Icons.qr_code_scanner_rounded,
                text: 'Arahkan kamera ke QR Code di kasir',
                background: Color(0x33FFFFFF),
                foreground: Colors.white,
                outlined: true,
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                // 1. Kamera selebar layar
                MobileScanner(
                  controller: controller,
                  fit: BoxFit.cover,
                  onDetect: _onDetect,
                ),

                // 2. Pesan error kamera / izin ditolak
                ValueListenableBuilder<MobileScannerState>(
                  valueListenable: controller,
                  builder: (context, state, _) {
                    final error = state.error;
                    if (error == null) return const SizedBox.shrink();
                    if (error.errorCode ==
                        MobileScannerErrorCode.permissionDenied) {
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _backToPermission(),
                      );
                      return const SizedBox.shrink();
                    }
                    return Container(
                      color: Colors.black,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Kamera tidak tersedia',
                        textAlign: TextAlign.center,
                        style: inter(size: 14, color: Colors.white),
                      ),
                    );
                  },
                ),

                // 3. Latar gelap dengan lubang di bingkai scan
                IgnorePointer(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _ScrimPainter(hole: frame, radius: 30),
                  ),
                ),

                // 4. Gradasi atas & bawah supaya teks mudah dibaca
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 140,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x80000000), Color(0x00000000)],
                        ),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 300,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0xCC000000)],
                        ),
                      ),
                    ),
                  ),
                ),

                // 5. Bingkai scan (sudut, garis scan, centang saat terdeteksi)
                Positioned.fromRect(
                  rect: frame,
                  child: IgnorePointer(
                    child: _ScanFrame(detected: detected, scanAnim: _scanAnim),
                  ),
                ),

                // 6. Petunjuk / status / error
                Positioned(
                  left: 24,
                  right: 24,
                  top: frame.bottom + 16,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.3),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: chip,
                    ),
                  ),
                ),

                // 7. Bar atas: tutup, judul, senter
                Positioned(
                  top: padding.top,
                  left: 0,
                  right: 0,
                  height: barH,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _GlassButton(
                          icon: Icons.close_rounded,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Scan QR Merchant',
                              style: inter(
                                size: 18,
                                weight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        ValueListenableBuilder<MobileScannerState>(
                          valueListenable: controller,
                          builder: (context, state, _) {
                            final torch = state.torchState;
                            if (torch == TorchState.unavailable) {
                              return const SizedBox(width: 42, height: 42);
                            }
                            final on = torch == TorchState.on;
                            return _GlassButton(
                              icon: on
                                  ? Icons.flash_on_rounded
                                  : Icons.flash_off_rounded,
                              active: on,
                              onTap: () => controller.toggleTorch(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // 8. Panel bawah: tombol klaim + kode manual
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: padding.bottom + 20,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ShutterButton(
                        active: detected,
                        pulse: _pulse,
                        onPressed: _onCapture,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        detected
                            ? 'Ketuk tombol untuk klaim poin'
                            : 'Scan dulu, lalu ketuk untuk klaim',
                        style: inter(
                          size: 12,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _ManualButton(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ManualCodePage(user: widget.user),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Komponen tampilan scanner
// ---------------------------------------------------------------------------

/// Latar gelap dengan lubang berujung membulat di bingkai scan.
class _ScrimPainter extends CustomPainter {
  const _ScrimPainter({required this.hole, required this.radius});

  final Rect hole;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(hole, Radius.circular(radius));
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = const Color(0x99222220));
    // Garis tipis halus di tepi lubang
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x26FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant _ScrimPainter old) =>
      old.hole != hole || old.radius != radius;
}

/// Bingkai scan: sudut membulat, garis scan kuning yang bergerak, dan
/// centang hijau saat QR terdeteksi.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame({required this.detected, required this.scanAnim});

  final bool detected;
  final Animation<double> scanAnim;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = c.maxWidth;
        return AnimatedScale(
          scale: detected ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(
                    end: detected ? AppColors.brandGreen : Colors.white,
                  ),
                  duration: const Duration(milliseconds: 250),
                  builder: (context, color, _) => CustomPaint(
                    painter: _CornersPainter(color: color ?? Colors.white),
                  ),
                ),
              ),
              if (!detected)
                AnimatedBuilder(
                  animation: scanAnim,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(scanAnim.value);
                    return Positioned(
                      left: 16,
                      right: 16,
                      top: 14 + t * (side - 32),
                      height: 3,
                      child: const _ScanLine(),
                    );
                  },
                ),
              Center(
                child: AnimatedScale(
                  scale: detected ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.elasticOut,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.brandGreen,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.brandGreen.withValues(alpha: 0.6),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 40,
                      color: AppColors.dark,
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

class _ScanLine extends StatelessWidget {
  const _ScanLine();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        gradient: LinearGradient(
          colors: [
            AppColors.yellow.withValues(alpha: 0),
            AppColors.yellow,
            AppColors.yellow.withValues(alpha: 0),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.yellow.withValues(alpha: 0.7),
            blurRadius: 12,
          ),
        ],
      ),
    );
  }
}

/// Empat sudut bingkai scan (membulat).
class _CornersPainter extends CustomPainter {
  const _CornersPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const len = 44.0;
    const r = 26.0;
    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      // kiri-atas
      ..moveTo(0, len)
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..lineTo(len, 0)
      // kanan-atas
      ..moveTo(w - len, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, len)
      // kanan-bawah
      ..moveTo(w, h - len)
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(w - len, h)
      // kiri-bawah
      ..moveTo(len, h)
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, h - len);

    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _CornersPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pill kecil untuk petunjuk, status, dan pesan error.
class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
    this.outlined = false,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(22),
        border: outlined ? Border.all(color: const Color(0x40FFFFFF)) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: inter(
                size: 13,
                weight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol bulat transparan (tutup / senter).
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? AppColors.yellow : const Color(0x33FFFFFF),
          border: Border.all(color: const Color(0x40FFFFFF)),
        ),
        child: Icon(
          icon,
          size: 22,
          color: active ? AppColors.dark : Colors.white,
        ),
      ),
    );
  }
}

/// Tombol "Masukkan kode manual".
class _ManualButton extends StatelessWidget {
  const _ManualButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(24));
    return SizedBox(
      width: 250,
      height: 48,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.keyboard_alt_outlined,
                  size: 20,
                  color: AppColors.dark,
                ),
                const SizedBox(width: 8),
                Text(
                  'Masukkan kode manual',
                  style: inter(size: 15, weight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol kuning bulat (gaya tombol rekam kamera). Berdenyut dan berubah
/// jadi centang saat QR terdeteksi.
class _ShutterButton extends StatefulWidget {
  const _ShutterButton({
    required this.onPressed,
    required this.active,
    required this.pulse,
  });

  final VoidCallback onPressed;
  final bool active;
  final Animation<double> pulse;

  @override
  State<_ShutterButton> createState() => _ShutterButtonState();
}

class _ShutterButtonState extends State<_ShutterButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active)
            AnimatedBuilder(
              animation: widget.pulse,
              builder: (context, _) {
                final t = Curves.easeOut.transform(widget.pulse.value);
                return Opacity(
                  opacity: (0.5 * (1 - t)).clamp(0.0, 1.0).toDouble(),
                  child: Transform.scale(
                    scale: 0.9 + 0.45 * t,
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: const BoxDecoration(
                        color: AppColors.yellow,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              },
            ),
          GestureDetector(
            onTapDown: (_) => setState(() => _down = true),
            onTapUp: (_) => setState(() => _down = false),
            onTapCancel: () => setState(() => _down = false),
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onPressed();
            },
            child: AnimatedScale(
              scale: _down ? 0.9 : 1.0,
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              child: Container(
                width: 84,
                height: 84,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.yellow
                          .withValues(alpha: widget.active ? 0.5 : 0.2),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.yellow,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: anim,
                        child: FadeTransition(opacity: anim, child: child),
                      ),
                      child: widget.active
                          ? const Icon(
                              Icons.check_rounded,
                              key: ValueKey('check'),
                              size: 36,
                              color: AppColors.dark,
                            )
                          : Image.asset(
                              'assets/images/ic_qr.png',
                              key: const ValueKey('qr'),
                              width: 28,
                              height: 28,
                              color: AppColors.dark,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ikon kamera kuning pada halaman izin. (TIDAK BERUBAH)
class _CameraIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 86;
    final sy = size.height / 73;
    canvas.scale(sx, sy);

    final yellow = Paint()..color = AppColors.yellow;

    // Tonjolan atas
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(22, 0, 42, 16),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      ),
      yellow,
    );
    // Badan
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 10, 86, 63),
        const Radius.circular(8),
      ),
      yellow,
    );
    // Lensa
    const c = Offset(43, 42);
    canvas.drawCircle(c, 17, Paint()..color = const Color(0xFFFFEAA6));
    canvas.drawCircle(c, 9.5, yellow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
