import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/claim_service.dart';
import '../services/reward_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/home_widgets.dart';
import '../widgets/reward_widgets.dart';
import 'katalog_reward_page.dart';
import 'reward_detail_page.dart';
import 'voucher_detail_page.dart';
import 'voucher_saya_page.dart';

/// 1. Reward: poin, Katalog Reward, Voucher Saya, Voucher Aktif,
/// dan Reward untuk kamu.
class RewardPage extends StatelessWidget {
  const RewardPage({super.key, required this.user});

  final AppUser user;

  static const String routeName = 'reward';

  static Route<void> route(AppUser user) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: routeName),
        builder: (_) => RewardPage(user: user),
      );

  void _openKatalog(BuildContext context) =>
      Navigator.of(context).push(KatalogRewardPage.route(user));

  void _openVoucherSaya(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => VoucherSayaPage(user: user)),
      );

  void _openVoucherDetail(BuildContext context, UserVoucher voucher) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VoucherDetailPage(user: user, voucher: voucher),
        ),
      );

  void _openDetail(BuildContext context, Reward reward) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RewardDetailPage(user: user, reward: reward),
        ),
      );

  Widget _seeAll(double top, VoidCallback onTap) {
    return Positioned(
      left: 285,
      top: top,
      width: 100,
      height: 22,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Align(
          alignment: Alignment.topRight,
          child: Text('Lihat semua >',
              style: inter(size: 12, color: const Color(0xFF858483))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
            listenable: Listenable.merge([
        ClaimService.instance,
        RewardService.instance,
        AuthService.instance,
      ]),
      builder: (context, _) {
        final points = ClaimService.instance.pointsOf(user);
        final rewards = RewardService.instance;
        final active = rewards.activeVouchersOf(user);
        final recommended = rewards.recommendedFor(points);

        return TuurnScaffold(
          user: user,
          current: NavTab.reward,
          children: [
            ...buildRewardHeader(
                context: context, title: 'Reward', showBack: false),
            ...buildRewardPointsCard(
                                points: points, avatarColor: AppColors.yellow, user: user),

            // Katalog Reward & Voucher Saya
            Positioned(
              left: 46,
              top: 261,
              width: 136,
              height: 125,
              child: RewardHubCard(
                label: 'Katalog Reward',
                subtitle: '${rewards.affordableCount(points)} reward',
                catalogArt: true,
                onTap: () => _openKatalog(context),
              ),
            ),
            Positioned(
              left: 231,
              top: 261,
              width: 136,
              height: 125,
              child: RewardHubCard(
                label: 'Voucher Saya',
                subtitle: '${active.length} aktif',
                catalogArt: false,
                onTap: () => _openVoucherSaya(context),
              ),
            ),

            // Voucher Aktif
            const Positioned(
              left: 27,
              top: 424,
              child: SectionTitle('Voucher Aktif'),
            ),
            _seeAll(425, () => _openVoucherSaya(context)),
            if (active.isEmpty)
              Positioned(
                left: 27,
                right: 27,
                top: 456,
                height: 166,
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: whiteCard(),
                  child: Text(
                    'Belum ada voucher aktif.\nTukar poinmu di Katalog Reward.',
                    textAlign: TextAlign.center,
                    style: inter(
                        size: 14, color: const Color(0xFF858483), height: 1.5),
                  ),
                ),
              )
            else
              Positioned(
                left: 0,
                top: 448,
                width: 412,
                height: 190,
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(
                    dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
                  ),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(27, 8, 27, 16),
                    itemCount: active.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 30),
                    itemBuilder: (context, i) => VoucherTicket(
                      reward: active[i].reward,
                      color: voucherColorAt(i),
                      onPakai: () => _openVoucherDetail(context, active[i]),
                    ),
                  ),
                ),
              ),

            // Reward untuk kamu
            const Positioned(
              left: 27,
              top: 663,
              child: SectionTitle('Reward untuk kamu'),
            ),
            _seeAll(664, () => _openKatalog(context)),
            for (var i = 0; i < recommended.length; i++)
              Positioned(
                left: 27 + i * 125.5,
                top: 696,
                width: 108,
                height: 116,
                child: RewardMiniCard(
                  reward: recommended[i],
                  onTap: () => _openDetail(context, recommended[i]),
                ),
              ),
          ],
        );
      },
    );
  }
}
