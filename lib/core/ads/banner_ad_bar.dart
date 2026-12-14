import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

import '../billing/billing.dart';
import '../config/app_config.dart';
import 'ad_config.dart';
import 'ads_init.dart';

/// Adaptive banner for the bottom of a screen. Collapses to nothing when ads
/// are disabled, unsupported (web) or while no ad has loaded, so the layout
/// never shows an empty box.
class BannerAdBar extends ConsumerStatefulWidget {
  const BannerAdBar({super.key});

  @override
  ConsumerState<BannerAdBar> createState() => _BannerAdBarState();
}

class _BannerAdBarState extends ConsumerState<BannerAdBar> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_requested || !AppConfig.adsEnabled || kIsWeb) return;
    _requested = true;
    // Consent first: wait until the consent flow lets ads start.
    if (AdsInit.adsReady.value) {
      _load();
    } else {
      AdsInit.adsReady.addListener(_onReady);
    }
  }

  void _onReady() {
    if (AdsInit.adsReady.value) {
      AdsInit.adsReady.removeListener(_onReady);
      if (mounted) _load();
    }
  }

  Future<void> _load() async {
    final width = MediaQuery.of(context).size.width.truncate();
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null || !mounted) return;
    final ad = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: size,
      request: AdRequest(nonPersonalizedAds: AdConfig.nonPersonalized),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          debugPrint('${AdsInit.logTag}: banner loaded');
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint(
            '${AdsInit.logTag}: banner ${error.code} ${error.message}',
          );
          ad.dispose();
        },
      ),
    );
    _ad = ad;
    await ad.load();
  }

  @override
  void dispose() {
    AdsInit.adsReady.removeListener(_onReady);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(billingProvider).pro) return const SizedBox.shrink();
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
