import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/reward_service.dart';
import '../widgets/glow_background.dart';
import '../widgets/plain_scaffold.dart';
import '../widgets/reward_dialogs.dart';
import '../widgets/reward_widgets.dart';
import 'katalog_reward_page.dart';

/// Voucher Saya: semua voucher yang sudah ditukar dan belum dipakai di outlet.
/// (Halaman ini tidak ada di file desain; gayanya mengikuti halaman Reward.)
class VoucherSayaPage extends StatelessWidget {
  const VoucherSayaPage({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RewardService.instance,
      builder: (context, _) {
        final vouchers = RewardService.instance.activeVouchersOf(user);
        final rows = (vouchers.length + 1) ~/ 2;
        final height = math.max(917.0, 200.0 + rows * 190 + 60);

        return PlainScaffold(
          glows: GlowPresets.rewardDetail,
          designHeight: height,
          children: [
            ...buildRewardHeader(context: context, title: 'Voucher Saya'),
            if (vouchers.isEmpty) ...[
              Positioned(
                left: 0,
                right: 0,
                top: 300,
                child: Center(
                  child: Text(
                    'Belum ada voucher aktif.\nTukar poinmu di Katalog Reward.',
                    textAlign: TextAlign.center,
                    style: inter(
                        size: 14, color: const Color(0xFF858483), height: 1.5),
                  ),
                ),
              ),
              Positioned(
                left: 54,
                top: 380,
                width: 304,
                height: 47,
                child: PillButton(
                  label: 'Lihat Katalog',
                  onPressed: () => Navigator.of(context)
                      .push(KatalogRewardPage.route(user)),
                ),
              ),
            ] else ...[
              Positioned(
                left: 42,
                top: 118,
                child: Text('${vouchers.length} voucher aktif',
                    style: inter(size: 14, color: const Color(0xFF6C6C6A))),
              ),
              for (var i = 0; i < vouchers.length; i++)
                Positioned(
                  left: i.isEven ? 42 : 221,
                  top: 152.0 + (i ~/ 2) * 190,
                  child: VoucherTicket(
                    reward: vouchers[i].reward,
                    color: voucherColorAt(i),
                    onPakai: () => showVoucherCode(context, vouchers[i], i),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
