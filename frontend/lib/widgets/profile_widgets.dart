import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

/// Jenis tampilan avatar di dalam lingkaran.
enum AvatarKind {
  /// Avatar awal (avatar.png): posisi & ukuran persis seperti di halaman Reward.
  original,

  /// Karakter setengah badan (bawahnya terpotong rata): menempel ke dasar
  /// lingkaran dan memenuhi lebar.
  bust,

  /// Hewan / karakter utuh: ditampilkan utuh di tengah lingkaran.
  creature,
}

/// Satu pilihan avatar bawaan aplikasi.
class AvatarOption {
  const AvatarOption({
    required this.id,
    required this.asset,
    required this.background,
    this.kind = AvatarKind.creature,
    this.aspect = 1,
  });

  final String id;
  final String asset;
  final Color background;
  final AvatarKind kind;

  /// Lebar / tinggi gambar (aset sudah dipotong rapat tanpa ruang kosong).
  final double aspect;
}

/// Avatar bawaan yang bisa dipilih di Ubah Profil.
/// Id pertama ("girl_yellow") adalah avatar awal / default.
const List<AvatarOption> kAvatarOptions = [
  AvatarOption(
    id: 'girl_yellow',
    asset: 'assets/images/avatar.png',
    background: AppColors.yellow,
    kind: AvatarKind.original,
    aspect: 444 / 498,
  ),
  AvatarOption(
    id: 'girl_wave',
    asset: 'assets/images/avatar_girl_wave.png',
    background: AppColors.yellow,
    kind: AvatarKind.bust,
    aspect: 1.0,
  ),
  AvatarOption(
    id: 'boy_school',
    asset: 'assets/images/avatar_boy_school.png',
    background: AppColors.brandGreen,
    kind: AvatarKind.bust,
    aspect: 0.908,
  ),
  AvatarOption(
    id: 'girl_note',
    asset: 'assets/images/avatar_girl_note.png',
    background: Color(0xFFFDEEAE),
    kind: AvatarKind.bust,
    aspect: 0.915,
  ),
  AvatarOption(
    id: 'hedgehog',
    asset: 'assets/images/avatar_hedgehog.png',
    background: Color(0xFFFDEEAE),
    aspect: 1.124,
  ),
  AvatarOption(
    id: 'chick',
    asset: 'assets/images/avatar_chick.png',
    background: AppColors.brandGreen,
    aspect: 0.685,
  ),
  AvatarOption(
    id: 'bee',
    asset: 'assets/images/avatar_bee.png',
    background: Color(0xFFDAF0CE),
    aspect: 1.315,
  ),
  AvatarOption(
    id: 'ladybug',
    asset: 'assets/images/avatar_ladybug.png',
    background: AppColors.yellow,
    aspect: 1.057,
  ),
  AvatarOption(
    id: 'otter',
    asset: 'assets/images/avatar_otter.png',
    background: AppColors.brandGreen,
    aspect: 0.8,
  ),
];

AvatarOption avatarById(String id) => kAvatarOptions.firstWhere(
      (a) => a.id == id,
      orElse: () => kAvatarOptions.first,
    );

/// Foto profil bulat: foto dari galeri kalau ada, kalau tidak avatar bawaan.
/// Ukuran lingkaran ([size]) ditentukan halaman pemanggil, jadi semua halaman
/// tetap memakai ukuran yang sama seperti sebelumnya.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.size,
    required this.avatarId,
    this.photoBytes,
    this.shadow = true,
    this.background,
  });

  final double size;
  final String avatarId;
  final Uint8List? photoBytes;
  final bool shadow;

  /// Warna latar lingkaran (kalau null, pakai warna bawaan avatar).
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
    } else if (option.kind == AvatarKind.original) {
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
    } else if (option.kind == AvatarKind.bust) {
      final h = size * 0.92;
      final w = h * option.aspect;
      content = Stack(
        children: [
          Positioned(
            left: (size - w) / 2,
            bottom: -size * 0.03,
            width: w,
            height: h,
            child: Image.asset(
              option.asset,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ],
      );
    } else {
      content = Padding(
        padding: EdgeInsets.all(size * 0.13),
        child: Image.asset(
          option.asset,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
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
