import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/merchant_service.dart';
import 'reward_widgets.dart';

/// Logo merchant dalam kotak [size] x [size].
/// Kopi Kenangan = hati merah, Roti'O & Fore = gambar logo,
/// merchant lain = lingkaran berisi inisial (ganti bila logo asli sudah ada).
class MerchantLogo extends StatelessWidget {
  const MerchantLogo({super.key, required this.name, this.size = 52});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget logo;
    switch (name) {
      case 'Kopi Kenangan':
        logo = HeartLogo(width: size * 0.88, height: size * 0.95);
        break;
      case "Roti'O":
        logo = Image.asset('assets/images/logo_rotio.png',
            width: size, height: size, fit: BoxFit.contain);
        break;
      case 'Fore':
        logo = Image.asset('assets/images/logo_fore.png',
            height: size * 0.9, fit: BoxFit.contain);
        break;
      default:
        logo = Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Text(
            name.isEmpty ? '?' : name[0].toUpperCase(),
            style: inter(size: size * 0.46, weight: FontWeight.w700),
          ),
        );
    }
    return SizedBox(width: size, height: size, child: Center(child: logo));
  }
}

/// Kartu merchant di halaman Merchant (336 x 77), kuning / hijau bergantian.
class MerchantListCard extends StatelessWidget {
  const MerchantListCard({
    super.key,
    required this.merchant,
    required this.yellow,
    required this.onTap,
  });

  final Merchant merchant;
  final bool yellow;
  final VoidCallback onTap;

  static const double width = 336;
  static const double height = 77;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(20));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: Material(
        color: yellow ? AppColors.yellow : AppColors.green,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                Positioned(
                  left: 17,
                  top: 12.5,
                  child: MerchantLogo(name: merchant.name, size: 52),
                ),
                Positioned(
                  left: 86,
                  top: 17,
                  right: 12,
                  child: Text(
                    merchant.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(size: 14, weight: FontWeight.w500),
                  ),
                ),
                Positioned(
                  left: 86,
                  top: 43,
                  child: Text('+${merchant.points} pts', style: inter(size: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
