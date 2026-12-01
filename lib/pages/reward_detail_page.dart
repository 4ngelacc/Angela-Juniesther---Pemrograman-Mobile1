import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/claim_service.dart';
import '../services/reward_service.dart';
import '../widgets/glow_background.dart';
import '../widgets/plain_scaffold.dart';
import '../widgets/reward_dialogs.dart';
import '../widgets/reward_widgets.dart';
import 'penukaran_voucher_page.dart';

/// 3. Detail Reward. Tombol "Tukar ... Poin" membuka popup konfirmasi;
/// "Ya, Tukar" membawa ke halaman Penukaran Voucher.
class RewardDetailPage extends StatelessWidget {
  const RewardDetailPage({super.key, required this.user, required this.reward});

  final AppUser user;
  final Reward reward;

  Future<void> _onTukar(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final points = ClaimService.instance.pointsOf(user);

    if (points < reward.cost) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(
              'Poin kamu belum cukup. Butuh ${formatPoints(reward.cost - points)} poin lagi.'),
        ));
      return;
    }

    final ok = await showTukarDialog(context, reward: reward, points: points);
    if (ok != true) return;

    final voucher = RewardService.instance.purchase(user, reward);
    if (voucher == null) return;

    nav.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PenukaranVoucherPage(
          user: user,
          voucher: voucher,
          remainingPoints: ClaimService.instance.pointsOf(user),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PlainScaffold(
      glows: GlowPresets.rewardDetail,
      children: [
        ...buildRewardHeader(context: context, title: 'Voucher Saya'),

        Positioned(left: 34, top: 118, child: RewardDetailTicket(reward: reward)),

        // Judul + outlet + pill
        Positioned(
          left: 34,
          right: 24,
          top: 287,
          child: Text(reward.detailTitle,
              style: inter(size: 18, weight: FontWeight.w600)),
        ),
        Positioned(
          left: 34,
          top: 314,
          child: Text(reward.outlet, style: inter(size: 12)),
        ),
        Positioned(
          left: 34,
          top: 338,
          child: PointsPill(cost: reward.cost, width: 70),
        ),
        Positioned(
          left: 138,
          top: 339,
          width: 130,
          height: 18,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 3,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Text('Berlaku s.d. ${formatDateLong(reward.offerUntil)}',
                style: inter(size: 10)),
          ),
        ),

        // Deskripsi
        Positioned(
          left: 34,
          top: 380.5,
          child: Text('Deskripsi',
              style: inter(size: 14, weight: FontWeight.w600)),
        ),
        Positioned(
          left: 34,
          top: 405.5,
          width: 346,
          child: Text(reward.description,
              style: inter(size: 14, height: 1.52)),
        ),

        // Syarat & Ketentuan
        Positioned(
          left: 34,
          top: 486.5,
          child: Text('Syarat & Ketentuan',
              style: inter(size: 14, weight: FontWeight.w600)),
        ),
        for (var i = 0; i < reward.terms.length; i++) ...[
          Positioned(
            left: 39,
            top: 510.5 + i * 22,
            child: Text('•', style: inter(size: 14, height: 1.52)),
          ),
          Positioned(
            left: 56,
            right: 24,
            top: 510.5 + i * 22,
            child: Text(reward.terms[i], style: inter(size: 14, height: 1.52)),
          ),
        ],

        // Tombol
        Positioned(
          left: 54,
          top: 809,
          width: 304,
          height: 48,
          child: PillButton(
            label: 'Tukar ${formatPoints(reward.cost)} Poin',
            onPressed: () => _onTukar(context),
          ),
        ),
      ],
    );
  }
}
