import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/reward_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/reward_widgets.dart';
import '../widgets/voucher_saya_widgets.dart';
import 'katalog_reward_page.dart';
import 'voucher_detail_page.dart';

/// Voucher Saya (desain Voucher Saya #1 & #2).
/// - Tab "Aktif": voucher yang sudah ditukar poin dan belum dipakai.
/// - Tab "Terpakai": voucher yang sudah digunakan di outlet.
/// Tombol "Gunakan" membuka halaman Detail Voucher (kode + QR).
class VoucherSayaPage extends StatefulWidget {
  const VoucherSayaPage({super.key, required this.user});

  final AppUser user;

  @override
  State<VoucherSayaPage> createState() => _VoucherSayaPageState();
}

class _VoucherSayaPageState extends State<VoucherSayaPage> {
  /// `true` = tab Aktif, `false` = tab Terpakai.
  bool _showActive = true;

  void _openDetail(UserVoucher voucher) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VoucherDetailPage(user: widget.user, voucher: voucher),
      ),
    );
  }

  Widget _tab({
    required String label,
    required double left,
    required double width,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Positioned(
      left: left,
      top: 114,
      width: width,
      height: 28,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.yellow : Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 2)),
            ],
          ),
          child: Text(
            label,
            style: inter(
              size: 14,
              weight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: RewardService.instance,
      builder: (context, _) {
        final service = RewardService.instance;
        final vouchers = _showActive
            ? service.activeVouchersOf(widget.user)
            : service.usedVouchersOf(widget.user);

        // 166 = posisi kartu pertama, 155 = jarak antar kartu,
        // + ruang untuk navigasi bawah.
        final height = math.max(917.0, 166.0 + vouchers.length * 155 + 130);

        return TuurnScaffold(
          user: widget.user,
          current: NavTab.reward,
          designHeight: height,
          children: [
            ...buildRewardHeader(context: context, title: 'Voucher Saya'),
            _tab(
              label: 'Aktif',
              left: 33,
              width: 80,
              selected: _showActive,
              onTap: () => setState(() => _showActive = true),
            ),
            _tab(
              label: 'Terpakai',
              left: 142,
              width: 79,
              selected: !_showActive,
              onTap: () => setState(() => _showActive = false),
            ),
            if (vouchers.isEmpty)
              ..._emptyState(context)
            else
              for (var i = 0; i < vouchers.length; i++)
                Positioned(
                  left: 34,
                  top: 166.0 + i * 155,
                  child: MyVoucherCard(
                    voucher: vouchers[i],
                    onGunakan:
                        _showActive ? () => _openDetail(vouchers[i]) : null,
                  ),
                ),
          ],
        );
      },
    );
  }

  List<Widget> _emptyState(BuildContext context) {
    return [
      Positioned(
        left: 0,
        right: 0,
        top: 300,
        child: Center(
          child: Text(
            _showActive
                ? 'Belum ada voucher aktif.\nTukar poinmu di Katalog Reward.'
                : 'Belum ada voucher yang terpakai.',
            textAlign: TextAlign.center,
            style: inter(size: 14, color: const Color(0xFF858483), height: 1.5),
          ),
        ),
      ),
      if (_showActive)
        Positioned(
          left: 54,
          top: 380,
          width: 304,
          height: 47,
          child: PillButton(
            label: 'Lihat Katalog',
            onPressed: () =>
                Navigator.of(context).push(KatalogRewardPage.route(widget.user)),
          ),
        ),
    ];
  }
}
