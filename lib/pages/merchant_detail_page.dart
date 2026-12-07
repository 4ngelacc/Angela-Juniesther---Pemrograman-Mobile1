import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../services/auth_service.dart';
import '../services/claim_service.dart';
import '../services/merchant_service.dart';
import '../services/reward_service.dart';
import '../widgets/design_frame.dart';
import '../widgets/glow_background.dart';
import '../widgets/merchant_widgets.dart';
import '../widgets/page_header.dart';
import '../widgets/reward_widgets.dart';
import 'reward_detail_page.dart';

const Color _kGreenTint = Color(0xFFE3F7DA);
const Color _kDeepGreen = Color(0xFF2F6B2A);
const Color _kHeartRed = Color(0xFFE5534B);
const Color _kLine = Color(0xFFE3E3E3);

/// Detail Merchant (halaman turunan, tanpa tombol scan).
///  - A. Siap klaim   : kartu status hijau "Siap klaim".
///  - B. Cooldown     : kartu status kuning + hitung mundur sampai bisa klaim lagi.
///  - C. Bagian bawah : Syarat & Ketentuan, Jam Operasional, Reward merchant.
///  - D. Cara klaim   : popup dari tombol "Cara klaim".
/// Aksi utama: Favorit & Petunjuk Arah.
class MerchantDetailPage extends StatelessWidget {
  const MerchantDetailPage({
    super.key,
    required this.user,
    required this.merchant,
  });

  final AppUser user;
  final Merchant merchant;

  void _toggleFavorite(BuildContext context) {
    HapticFeedback.selectionClick();
    final added = FavoriteMerchants.instance.toggle(user, merchant);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(milliseconds: 1500),
        content: Text(added
            ? '${merchant.name} ditambahkan ke favorit'
            : '${merchant.name} dihapus dari favorit'),
      ));
  }

  Future<void> _directions(BuildContext context) async {
    await Clipboard.setData(
        ClipboardData(text: '${merchant.name}, ${merchant.address}'));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(
            'Alamat ${merchant.name} disalin. Tempel di Google Maps untuk petunjuk arah.'),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final extraTop = math.max(mq.padding.top - 24, 0.0);

    return Scaffold(
      backgroundColor: Colors.white,
      body: GlowBackground(
        glows: GlowPresets.rewardDetail,
        child: ListenableBuilder(
          listenable: FavoriteMerchants.instance,
          builder: (context, _) {
            final fav = FavoriteMerchants.instance.isFavorite(user, merchant);
            return Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Isi halaman (scroll). Header ikut ter-scroll bersama isi.
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(top: extraTop),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Scaled(
                              height: 100,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  ...buildRewardHeader(
                                      context: context,
                                      title: 'Detail Merchant'),
                                  Positioned(
                                    left: 356,
                                    top: 53,
                                    width: 40,
                                    height: 36,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _toggleFavorite(context),
                                      child: Center(
                                          child: _HeartIcon(
                                              active: fav, size: 24)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _Scaled(
                                child: _Body(user: user, merchant: merchant)),
                          ],
                        ),
                      ),
                    ),

                // Tombol bawah tetap
                Container(
                  padding: EdgeInsets.only(bottom: mq.padding.bottom),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0x1A000000))),
                  ),
                  child: _Scaled(
                    height: 79,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 126,
                            child: _FavoriteButton(
                              active: fav,
                              onTap: () => _toggleFavorite(context),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _DirectionsButton(
                              onTap: () => _directions(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                  ],
                ),
                // Status bar tetap di atas (tidak ikut scroll)
                buildStickyHeaderLayer(
                  headers: const [PageHeader.statusBar()],
                  extraTop: extraTop,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Menskalakan isi (lebar acuan 412px) mengikuti lebar layar.
class _Scaled extends StatelessWidget {
  const _Scaled({required this.child, this.height});

  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.fitWidth,
      alignment: Alignment.topCenter,
      child: SizedBox(width: kDesignWidth, height: height, child: child),
    );
  }
}

class _HeartIcon extends StatelessWidget {
  const _HeartIcon({required this.active, required this.size});

  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
      child: Icon(
        active ? Icons.favorite : Icons.favorite_border,
        key: ValueKey<bool>(active),
        size: size,
        color: active ? _kHeartRed : AppColors.dark,
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.active, required this.onTap});

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(14));
    return SizedBox(
      height: 55,
      child: Material(
        color: Colors.white,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: AppColors.dark, width: 1.2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _HeartIcon(active: active, size: 18),
                const SizedBox(width: 6),
                Text('Favorit', style: inter(size: 15, weight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DirectionsButton extends StatelessWidget {
  const _DirectionsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(14));
    return SizedBox(
      height: 55,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: radius,
          boxShadow: kButtonShadow,
        ),
        child: Material(
          color: AppColors.green,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Center(
              child: Text('Petunjuk Arah',
                  style: inter(size: 16, weight: FontWeight.w700)),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Isi halaman
// ---------------------------------------------------------------------------

class _Body extends StatelessWidget {
  const _Body({required this.user, required this.merchant});

  final AppUser user;
  final Merchant merchant;

  String _two(int v) => v.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final open = merchant.isOpenAt(now);
    final today = merchant.hoursFor(now);
    final subtitle = '${merchant.category} · ${merchant.distanceText} · '
        '${open ? 'Buka s.d. ${_two(today.close)}.00' : 'Tutup'}';
    final rewards = RewardService.instance.catalog
        .where((r) => r.outlet == merchant.name)
        .take(4)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Foto merchant (placeholder: logo di atas gradasi palet aplikasi)
        Container(
          height: 172,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE29A), Color(0xFFD8F0C6)],
            ),
          ),
          child: Center(
            child: Container(
              width: 124,
              height: 124,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0x99FFFFFF),
                shape: BoxShape.circle,
              ),
              child: MerchantLogo(name: merchant.name, size: 92),
            ),
          ),
        ),

        // Nama + status buka
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  merchant.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(size: 26, weight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: open ? const Color(0xFFE0FDE2) : const Color(0xFFFFE4E1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  open ? 'Buka' : 'Tutup',
                  style: inter(
                    size: 12,
                    weight: FontWeight.w700,
                    color: open ? AppColors.link : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
          child: Text(subtitle, style: inter(size: 13)),
        ),

        // Promo
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(20, 19, 20, 0),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [_kGreenTint, Color(0xFFF4FCEF)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.link, width: 1.2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    merchant.promoLabel,
                    style: inter(
                        size: 11, weight: FontWeight.w700, color: _kDeepGreen),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _showHowToClaim(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        'Cara klaim ›',
                        style: inter(
                            size: 12, weight: FontWeight.w700, color: _kDeepGreen),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(merchant.promoTitle,
                  style: inter(size: 28, weight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(merchant.promoDesc, style: inter(size: 12)),
            ],
          ),
        ),

        // Reward klaim
        Container(
          height: 52,
          margin: const EdgeInsets.fromLTRB(20, 17, 20, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kLine),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Reward klaim',
                  style: inter(size: 13, color: const Color(0xFF555553))),
              Text('+${merchant.points} Green Points',
                  style: inter(size: 16, weight: FontWeight.w700)),
            ],
          ),
        ),

        // Status klaim (siap klaim / cooldown)
        _ClaimStatusCard(user: user, merchant: merchant),

        // Alamat
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: Text('Alamat', style: inter(size: 16, weight: FontWeight.w700)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Text(merchant.address, style: inter(size: 13)),
        ),
        Container(
          height: 70,
          margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF1F8EC), Color(0xFFFFF6DA)],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kLine),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_on, size: 22, color: AppColors.link),
              const SizedBox(width: 6),
              Text('Peta lokasi', style: inter(size: 13)),
            ],
          ),
        ),

        // Syarat & Ketentuan
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
          child: Text('Syarat & Ketentuan',
              style: inter(size: 16, weight: FontWeight.w700)),
        ),
        for (final term in merchant.terms)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.dark,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(term, style: inter(size: 13, height: 1.4))),
              ],
            ),
          ),

        // Jam Operasional
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 4),
          child: Text('Jam Operasional',
              style: inter(size: 16, weight: FontWeight.w700)),
        ),
        for (final h in merchant.hours)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0x14000000))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(h.label, style: inter(size: 13)),
                Text(h.range, style: inter(size: 13, weight: FontWeight.w700)),
              ],
            ),
          ),

        // Reward dari merchant ini
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 30, 20, 12),
          child: Text('Reward dari Merchant Ini',
              style: inter(size: 16, weight: FontWeight.w700)),
        ),
        if (rewards.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Belum ada reward untuk merchant ini.',
                style: inter(size: 13, color: AppColors.subtitle)),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (var i = 0; i < rewards.length; i++)
                  _RewardTile(
                    reward: rewards[i],
                    yellow: i.isEven,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            RewardDetailPage(user: user, reward: rewards[i]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 32),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu status klaim: A (siap klaim) <-> B (cooldown + hitung mundur)
// ---------------------------------------------------------------------------

class _ClaimStatusCard extends StatefulWidget {
  const _ClaimStatusCard({required this.user, required this.merchant});

  final AppUser user;
  final Merchant merchant;

  @override
  State<_ClaimStatusCard> createState() => _ClaimStatusCardState();
}

class _ClaimStatusCardState extends State<_ClaimStatusCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Perbarui hitung mundur tiap detik.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _countdown(Duration d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final left =
        ClaimService.instance.cooldownLeft(widget.user, widget.merchant.name);
    final cooling = left != null;

    const readyText = _kDeepGreen;
    const coolText = Color(0xFF7A4A00);
    final text = cooling ? coolText : readyText;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey<bool>(cooling),
        width: double.infinity,
        height: 74,
        margin: const EdgeInsets.fromLTRB(20, 17, 20, 0),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
        decoration: BoxDecoration(
          color: cooling ? const Color(0xFFFFF1CF) : _kGreenTint,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: cooling ? const Color(0xFFE2A93B) : AppColors.link,
            width: 1.2,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(cooling ? 'Cooldown aktif' : 'Status klaim kamu',
                      style: inter(size: 12, color: text)),
                  Text(
                    cooling ? _countdown(left) : '✓ Siap klaim',
                    style: inter(
                      size: cooling ? 24 : 20,
                      weight: FontWeight.w800,
                      color: text,
                    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
            ),
            Text(
              cooling ? 'sampai bisa klaim lagi' : 'Scan di kasir',
              style: inter(size: 12, weight: FontWeight.w700, color: text),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu reward (179 lebar) di bagian "Reward dari Merchant Ini"
// ---------------------------------------------------------------------------

class _RewardTile extends StatelessWidget {
  const _RewardTile({
    required this.reward,
    required this.yellow,
    required this.onTap,
  });

  final Reward reward;
  final bool yellow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(12));
    return SizedBox(
      width: 179,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: radius,
          boxShadow: kFieldShadow,
        ),
        child: Material(
          color: Colors.white,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 80,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: yellow
                          ? const Color(0xFFFFE9A8)
                          : const Color(0xFFD8F0C6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(reward.ticketLabel, style: inter(size: 12)),
                        Text(reward.ticketValue,
                            style: inter(size: 24, weight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                    child: Text(
                      reward.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(size: 15, weight: FontWeight.w700),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                    child: Text(reward.outlet, style: inter(size: 12)),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 4),
                    child: PointsPill(cost: reward.cost, width: 76),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// D. Popup "Cara Klaim Poin"
// ---------------------------------------------------------------------------

Future<void> _showHowToClaim(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x66000000),
    builder: (_) => const _HowToClaimSheet(),
  );
}

class _HowToClaimSheet extends StatelessWidget {
  const _HowToClaimSheet();

  static const List<List<String>> _steps = [
    ['Bawa wadah sendiri', 'Tumbler, kotak makan, atau botol'],
    ['Bayar & minta diskon', 'Kasir memberi diskon wadah sendiri'],
    ['Buka tab Scan di navbar', 'Pindai QR di kasir, poin masuk otomatis'],
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: _Scaled(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 56,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.brandGreen,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 22),
              Text('Cara Klaim Poin',
                  style: inter(size: 18, weight: FontWeight.w700)),
              const SizedBox(height: 14),
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 12, 28, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.green,
                          shape: BoxShape.circle,
                        ),
                        child: Text('${i + 1}',
                            style: inter(size: 16, weight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_steps[i][0],
                                style: inter(size: 15, weight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(_steps[i][1],
                                style: inter(size: 12, color: _kSubtleText)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                      boxShadow: kButtonShadow,
                    ),
                    child: Material(
                      color: AppColors.green,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.of(context).pop(),
                        child: Center(
                          child: Text('Mengerti',
                              style: inter(size: 17, weight: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const Color _kSubtleText = Color(0xFF7F7F7F);
