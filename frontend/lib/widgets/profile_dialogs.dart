import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'design_frame.dart';

/// Dialog "Keluar dari Akun?". Mengembalikan `true` kalau user menekan
/// "Ya, Keluar". Ukuran mengikuti skala desain (lebar acuan 412px).
Future<bool?> showLogoutDialog(BuildContext context) {
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: const Color(0x33000000),
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (ctx, _, _) => const _ScaledDialog(
      width: 323,
      height: 169,
      child: _LogoutDialogBody(),
    ),
    transitionBuilder: (ctx, anim, _, child) =>
        FadeTransition(opacity: anim, child: child),
  );
}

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

class _LogoutDialogBody extends StatelessWidget {
  const _LogoutDialogBody();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
        boxShadow: [
          BoxShadow(
              color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 21,
            child: Center(
              child: Text('Keluar dari Akun?',
                  style: inter(size: 18, weight: FontWeight.w600)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 46,
            child: Text(
              'Kamu perlu login lagi untuk mengumpulkan\npoin.',
              textAlign: TextAlign.center,
              style: inter(size: 12, height: 1.33),
            ),
          ),
          Positioned(
            left: 28,
            top: 105,
            width: 121,
            height: 38,
            child: _DialogButton(
              label: 'Batal',
              green: false,
              onTap: () => Navigator.of(context).pop(false),
            ),
          ),
          Positioned(
            left: 176,
            top: 105,
            width: 122,
            height: 38,
            child: _DialogButton(
              label: 'Ya, Keluar',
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
