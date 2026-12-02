import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'design_frame.dart';

/// Batas bawah panel header pada koordinat desain (412 x 917).
const double kHeaderBottom = 100;

/// Header halaman yang jelas: panel putih (menutup area status bar) dengan
/// sudut bawah membulat + bayangan lembut, tombol kembali bulat hijau muda,
/// dan judul tebal di tengah.
///
/// Panggil PALING PERTAMA di daftar `children` (supaya panel berada di
/// belakang konten lain). Koordinat mengikuti desain 412 x 917.
List<Widget> buildPageHeader({
  required BuildContext context,
  required String title,
  bool showBack = true,
  IconData icon = Icons.arrow_back_rounded,
  Color? titleColor,
}) {
  return [
    // Panel putih. Dibuat memanjang ke atas supaya status bar ikut putih.
    const Positioned(
      left: 0,
      width: kDesignWidth,
      top: -400,
      height: 400 + kHeaderBottom,
      child: _HeaderPanel(),
    ),
    if (showBack)
      Positioned(
        left: 18,
        top: 54,
        width: 36,
        height: 36,
        child: _HeaderBackButton(
          icon: icon,
          onTap: () => Navigator.of(context).maybePop(),
        ),
      ),
    Positioned(
      left: 0,
      right: 0,
      top: 59,
      child: Center(
        child: Text(
          title,
          style: inter(
            size: 20,
            weight: FontWeight.w600,
            color: titleColor ?? AppColors.dark,
          ),
        ),
      ),
    ),
  ];
}

class _HeaderPanel extends StatelessWidget {
  const _HeaderPanel();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F333331),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
    );
  }
}

class _HeaderBackButton extends StatelessWidget {
  const _HeaderBackButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.brandGreen.withValues(alpha: 0.28),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Center(child: Icon(icon, size: 20, color: AppColors.dark)),
      ),
    );
  }
}
