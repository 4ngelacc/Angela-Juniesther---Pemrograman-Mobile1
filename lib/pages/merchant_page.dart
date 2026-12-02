import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/merchant_service.dart';
import '../widgets/app_shell.dart';
import '../widgets/glow_background.dart';
import '../widgets/merchant_widgets.dart';
import '../widgets/reward_widgets.dart';
import 'merchant_detail_page.dart';

/// Merchant: daftar toko / cafe mitra + kolom cari.
/// Ketuk kartu -> Detail Merchant. Terbuka dari tab Merchant di navigasi bawah.
class MerchantPage extends StatefulWidget {
  const MerchantPage({super.key, required this.user});

  final AppUser user;

  static const String routeName = 'merchant';

  static Route<void> route(AppUser user) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: routeName),
        builder: (_) => MerchantPage(user: user),
      );

  @override
  State<MerchantPage> createState() => _MerchantPageState();
}

class _MerchantPageState extends State<MerchantPage> {
  final TextEditingController _search = TextEditingController();

  // Glow kuning lembut di bagian atas, seperti desain.
  static final List<GlowSpec> _glows = [
    GlowSpec(
      center: (s) => Offset(s.width * 0.62, 110),
      rx: 360,
      ry: 430,
      color: const Color(0xFFFDEEAE),
      profile: const [
        [0, 1], [.09, .97], [.27, .76], [.45, .43], [.64, .19], [.82, .05], [1, 0],
      ],
    ),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Merchant> get _results {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return MerchantService.merchants;
    return MerchantService.merchants
        .where((m) =>
            m.name.toLowerCase().contains(q) ||
            m.category.toLowerCase().contains(q))
        .toList();
  }

  void _open(Merchant m) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MerchantDetailPage(user: widget.user, merchant: m),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _results;
    // 178 = awal kartu pertama, 101 = jarak antar kartu, + ruang navigasi.
    final height = math.max(917.0, 178.0 + items.length * 101 + 130);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: TuurnScaffold(
        user: widget.user,
        current: NavTab.merchant,
        glows: _glows,
        designHeight: height,
        resizeToAvoidBottomInset: false,
        children: [
          ...buildRewardHeader(context: context, title: 'Merchant'),

          // Kolom cari
          Positioned(
            left: 36,
            top: 107,
            width: 337,
            height: 34,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                boxShadow: kFieldShadow,
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  const Icon(Icons.search, size: 24, color: AppColors.dark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.search,
                      cursorColor: AppColors.dark,
                      style: inter(),
                      decoration: InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                        hintText: 'Cari toko atau cafe...',
                        hintStyle: inter(color: const Color(0xFFC9C9C9)),
                      ),
                    ),
                  ),
                  if (_search.text.isNotEmpty)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(_search.clear),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(Icons.close, size: 18, color: AppColors.dark),
                      ),
                    ),
                ],
              ),
            ),
          ),

          if (items.isEmpty)
            Positioned(
              left: 0,
              right: 0,
              top: 200,
              child: Center(
                child: Text('Merchant tidak ditemukan',
                    style: inter(size: 14, color: AppColors.subtitle)),
              ),
            ),

          for (var i = 0; i < items.length; i++)
            Positioned(
              left: 36,
              top: 178.0 + i * 101,
              width: MerchantListCard.width,
              height: MerchantListCard.height,
              child: MerchantListCard(
                merchant: items[i],
                yellow: i.isEven,
                onTap: () => _open(items[i]),
              ),
            ),
        ],
      ),
    );
  }
}
