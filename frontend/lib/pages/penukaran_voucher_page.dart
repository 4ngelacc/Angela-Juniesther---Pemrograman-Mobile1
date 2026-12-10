import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/reward_service.dart';
import '../widgets/glow_background.dart';
import '../widgets/plain_scaffold.dart';
import '../widgets/reward_widgets.dart';
import '../widgets/tuurn_graphics.dart';
import 'katalog_reward_page.dart';
import 'reward_page.dart';
import 'voucher_saya_page.dart';

/// 4. Penukaran Voucher: tampil setelah "Ya, Tukar".
/// Sisa poin = poin sebelum tukar dikurangi harga voucher.
class PenukaranVoucherPage extends StatelessWidget {
  const PenukaranVoucherPage({
    super.key,
    required this.user,
    required this.voucher,
    required this.remainingPoints,
  });

  final AppUser user;
  final UserVoucher voucher;
  final int remainingPoints;

  void _lihatVoucherSaya(BuildContext context) {
    final nav = Navigator.of(context);
    nav.popUntil(
      (r) => r.isFirst || r.settings.name == RewardPage.routeName,
    );
    nav.push(MaterialPageRoute<void>(builder: (_) => VoucherSayaPage(user: user)));
  }

  void _kembaliKeKatalog(BuildContext context) {
    final nav = Navigator.of(context);
    var found = false;
    nav.popUntil((r) {
      if (r.settings.name == KatalogRewardPage.routeName) {
        found = true;
        return true;
      }
      return r.isFirst || r.settings.name == RewardPage.routeName;
    });
    if (!found) nav.push(KatalogRewardPage.route(user));
  }

  @override
  Widget build(BuildContext context) {
    final reward = voucher.reward;

    return PlainScaffold(
      glows: GlowPresets.rewardDetail,
      children: [
        ...buildRewardHeader(context: context, title: 'Voucher Saya'),

        // Badge centang
        const Positioned(left: 131, top: 131, child: SuccessBadge(size: 150)),

        Positioned(
          left: 0,
          right: 0,
          top: 314,
          child: Center(
            child: Text('Voucher Berhasil Ditukar!', style: inter(size: 28)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 350.5,
          child: Center(
            child: Text(
              '${formatPoints(reward.cost)} poin terpakai | '
              'sisa ${formatPoints(remainingPoints)} poin',
              style: inter(size: 14, color: const Color(0xFF989997)),
            ),
          ),
        ),

        // Voucher hijau + kode
        Positioned(
          left: 116.5,
          top: 407,
          child: VoucherTicket(
            reward: reward,
            color: AppColors.green,
            style: TicketStyle.large,
            code: voucher.code,
          ),
        ),

        // Tombol
        Positioned(
          left: 54,
          top: 700,
          width: 304,
          height: 47,
          child: PillButton(
            label: 'Lihat Voucher Saya',
            onPressed: () => _lihatVoucherSaya(context),
          ),
        ),
        Positioned(
          left: 54,
          top: 775,
          width: 304,
          height: 47,
          child: PillButton(
            label: 'Kembali ke Katalog',
            green: false,
            onPressed: () => _kembaliKeKatalog(context),
          ),
        ),
      ],
    );
  }
}
