import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Satu pilihan avatar bawaan aplikasi.
class AvatarOption {
  const AvatarOption({
    required this.id,
    required this.asset,
    required this.background,
    this.isCharacter = false,
  });

  final String id;
  final String asset;
  final Color background;

  /// `true` = karakter (memenuhi lingkaran), `false` = ikon di tengah + padding.
  final bool isCharacter;
}

/// Avatar bawaan yang bisa dipilih di Ubah Profil (semua dari aset aplikasi).
/// Id pertama ("girl_yellow") adalah avatar default.
const List<AvatarOption> kAvatarOptions = [
  AvatarOption(
    id: 'girl_yellow',
    asset: 'assets/images/avatar.png',
    background: AppColors.yellow,
    isCharacter: true,
  ),
  AvatarOption(
    id: 'girl_green',
    asset: 'assets/images/avatar.png',
    background: AppColors.brandGreen,
    isCharacter: true,
  ),
  AvatarOption(
    id: 'plant',
    asset: 'assets/images/plant.png',
    background: Color(0xFFFDEEAE),
  ),
  AvatarOption(
    id: 'cup',
    asset: 'assets/images/cup.png',
    background: AppColors.brandGreen,
  ),
  AvatarOption(
    id: 'medal',
    asset: 'assets/images/medal.png',
    background: Color(0xFFDAF0CE),
  ),
  AvatarOption(
    id: 'coin',
    asset: 'assets/images/coin.png',
    background: AppColors.yellow,
  ),
];

AvatarOption avatarById(String id) => kAvatarOptions.firstWhere(
      (a) => a.id == id,
      orElse: () => kAvatarOptions.first,
    );

/// Foto profil bulat: foto dari galeri kalau ada, kalau tidak avatar bawaan.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.size,
    required this.avatarId,
    this.photoBytes,
        this.shadow = true,
    this.background,        // <-- TAMBAH
  });

  final double size;
  final String avatarId;
  final Uint8List? photoBytes;
  final bool shadow;

 
  final Color? background;  

  @override
  Widget build(BuildContext context) {
    final option = avatarById(avatarId);
    final bytes = photoBytes;

    final Widget content;
    if (bytes != null) {
      content = Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
    } else if (option.isCharacter) {
      // Posisi & ukuran sama seperti avatar di halaman Reward.
      content = Stack(
        children: [
          Positioned(
            left: -size * 0.0325,
            top: -size * 0.117,
            width: size * 1.078,
            child: Image.asset(option.asset),
          ),
        ],
      );
    } else {
      content = Padding(
        padding: EdgeInsets.all(size * 0.2),
        child: Image.asset(option.asset, fit: BoxFit.contain),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
                color: background ?? option.background,
        shape: BoxShape.circle,
        boxShadow: shadow ? kFieldShadow : null,
      ),
      child: ClipOval(child: content),
    );
  }
}

/// Tombol pill hijau (Keluar / Simpan). Ukuran mengikuti Positioned induknya.
class ProfilePillButton extends StatelessWidget {
  const ProfilePillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = AppColors.green,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(28));
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        boxShadow: kButtonShadow,
      ),
      child: Material(
        color: color,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Center(
            child: Text(label, style: inter(size: 20, weight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}
