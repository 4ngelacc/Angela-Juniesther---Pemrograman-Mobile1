import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/claim_service.dart';
import '../services/reward_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/home_widgets.dart';
import '../widgets/profile_dialogs.dart';
import '../widgets/profile_widgets.dart';
import '../widgets/reward_widgets.dart';
import 'edit_profile_page.dart';
import 'login_page.dart';

/// Profil Saya. Terbuka dari ikon Profile di navigasi bawah.
///  - Poin   : poin user saat ini.
///  - Klaim  : jumlah reward yang sudah dipakai.
///  - Voucher: jumlah voucher yang sudah ditukar poin tapi belum dipakai.
/// Tombol Keluar -> dialog konfirmasi -> kembali ke halaman Login.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.user});

  final AppUser user;

  static const String routeName = 'profile';

  static Route<void> route(AppUser user) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: routeName),
        builder: (_) => ProfilePage(user: user),
      );

  void _openEdit(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => EditProfilePage(user: user)),
      );

  void _comingSoon(BuildContext context, String name) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Halaman $name belum tersedia')));
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showLogoutDialog(context);
    if (ok != true || !context.mounted) return;
    // Hapus token di server dan di app.
    await AuthService.instance.logout();
    if (!context.mounted) return;
    // Hapus semua halaman, lalu tampilkan Login.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  Widget _stat(double centerX, String value, String label) {
    return Positioned(
      left: centerX - 45,
      top: 13,
      width: 90,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: inter(size: 24, weight: FontWeight.w600, height: 1.2)),
          const SizedBox(height: 1.5),
          Text(label, style: inter(size: 12, color: kSubtle, height: 1.2)),
        ],
      ),
    );
  }

  Widget _menuRow({
    required double top,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Positioned(
      left: 50,
      top: top,
      width: 313,
      height: 56,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Stack(
            children: [
              Positioned(
                left: 1,
                top: 11,
                width: 34,
                height: 34,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: AppColors.green,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 22, color: Colors.white),
                ),
              ),
              Positioned(
                left: 53,
                top: 0,
                bottom: 0,
                child: Center(child: Text(label, style: inter(size: 14))),
              ),
              const Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Icon(Icons.chevron_right,
                      size: 22, color: Color(0xFF8E8E8E)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider(double top) => Positioned(
        left: 50,
        top: top,
        width: 313,
        height: 1,
        child: const ColoredBox(color: Color(0xFF9A9A9A)),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AuthService.instance,
        ClaimService.instance,
        RewardService.instance,
      ]),
      builder: (context, _) {
        final points = ClaimService.instance.pointsOf(user);
        final claimed = RewardService.instance.usedVouchersOf(user).length;
        final vouchers = RewardService.instance.activeCountOf(user);

        return TuurnScaffold(
          user: user,
          current: NavTab.profile,
          children: [
            ...buildRewardHeader(
                context: context, title: 'Profil Saya', showBack: false),

            // Foto profil, nama, email
            Positioned(
              left: 157,
              top: 110,
              width: 98,
              height: 98,
              child: ProfileAvatar(
                size: 98,
                avatarId: user.avatarId,
                photoBytes: user.photoBytes,
              ),
            ),
            Positioned(
              left: 40,
              right: 40,
              top: 222,
              child: Text(
                user.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(size: 20, weight: FontWeight.w500),
              ),
            ),
            Positioned(
              left: 40,
              right: 40,
              top: 249,
              child: Text(
                user.email,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(size: 12, color: kSubtle),
              ),
            ),

            // Kartu statistik
            Positioned(
              left: 52,
              top: 290,
              width: 311,
              height: 71,
              child: Container(
                decoration: whiteCard(),
                child: Stack(
                  children: [
                    _stat(63, '$points', 'Poin'),
                    _stat(154, '$claimed', 'Klaim'),
                    _stat(250, '$vouchers', 'Voucher'),
                  ],
                ),
              ),
            ),

            // Menu
            _menuRow(
              top: 421,
              label: 'Ubah Profil',
              icon: Icons.person,
              onTap: () => _openEdit(context),
            ),
            _divider(476.5),
            _menuRow(
              top: 477,
              label: 'Notifikasi',
              icon: Icons.notifications,
              onTap: () => _comingSoon(context, 'Notifikasi'),
            ),
            _divider(533.5),
            _menuRow(
              top: 534,
              label: 'Bantuan & Tentang Aplikasi',
              icon: Icons.question_mark_rounded,
              onTap: () => _comingSoon(context, 'Bantuan & Tentang Aplikasi'),
            ),

            // Keluar
            Positioned(
              left: 51,
              top: 726,
              width: 305,
              height: 40,
              child: ProfilePillButton(
                label: 'Keluar',
                onTap: () => _logout(context),
              ),
            ),
          ],
        );
      },
    );
  }
}
