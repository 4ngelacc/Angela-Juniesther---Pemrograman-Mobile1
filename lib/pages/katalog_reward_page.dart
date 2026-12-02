import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/claim_service.dart';
import '../services/reward_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/glow_background.dart';
import '../widgets/reward_widgets.dart';
import 'reward_detail_page.dart';

/// 2. Katalog Reward: semua reward yang bisa ditukar dengan poin.
/// Tombol Semua / Diskon / Gratis / Voucher menyaring daftar.
class KatalogRewardPage extends StatefulWidget {
  const KatalogRewardPage({super.key, required this.user});

  final AppUser user;

  static const String routeName = 'katalog';

  static Route<void> route(AppUser user) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: routeName),
        builder: (_) => KatalogRewardPage(user: user),
      );

  @override
  State<KatalogRewardPage> createState() => _KatalogRewardPageState();
}

class _Tab {
  const _Tab(this.label, this.type, this.left, this.width);

  final String label;

  /// `null` = Semua.
  final RewardType? type;
  final double left;
  final double width;
}

class _KatalogRewardPageState extends State<KatalogRewardPage> {
  static const _tabs = [
    _Tab('Semua', null, 28, 78),
    _Tab('Diskon', RewardType.discount, 121, 83),
    _Tab('Gratis', RewardType.free, 212, 81),
    _Tab('Voucher', RewardType.voucher, 305, 81),
  ];

  RewardType? _filter;

  void _openDetail(Reward reward) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RewardDetailPage(user: widget.user, reward: reward),
      ),
    );
  }

  Widget _tab(_Tab t) {
    final active = t.type == _filter;
    return Positioned(
      left: t.left,
      top: 269,
      width: t.width,
      height: 26,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _filter = t.type),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.green : Colors.white,
            borderRadius: BorderRadius.circular(13),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 2)),
            ],
          ),
          child: Text(t.label, style: inter(size: 14)),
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
        final points = ClaimService.instance.pointsOf(widget.user);
        final items = RewardService.instance.filter(_filter);
        final rows = (items.length + 1) ~/ 2;
        // 313 = awal kartu pertama, 222 = jarak antar baris,
        // + ruang untuk navigasi bawah.
        final height = math.max(917.0, 313.0 + rows * 222 + 120);

        return TuurnScaffold(
          user: widget.user,
          current: NavTab.reward,
          glows: GlowPresets.katalog,
          designHeight: height,
          children: [
            ...buildRewardHeader(context: context, title: 'Katalog Reward'),
            ...buildRewardPointsCard(
                                points: points, avatarColor: AppColors.green, user: widget.user),
            for (final t in _tabs) _tab(t),
            for (var i = 0; i < items.length; i++)
              Positioned(
                left: i.isEven ? 28 : 224,
                top: 313.0 + (i ~/ 2) * 222,
                width: 161,
                height: 190,
                child: RewardGridCard(
                  reward: items[i],
                  onTap: () => _openDetail(items[i]),
                ),
              ),
          ],
        );
      },
    );
  }
}
