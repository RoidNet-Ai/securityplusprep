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
    // A fixed 320x50 banner, not an anchored adaptive one. The adaptive size
    // comes from a platform call made before the request, and a device run that
    // drew no ad also logged nothing at all after ready: exactly what a call
    // that hangs or throws there looks like from the outside. A fixed size has
    // nothing to hang on.
    const size = AdSize.banner;
    try {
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
      debugPrint(
        '${AdsInit.logTag}: banner requesting ${AdConfig.bannerUnitId}',
      );
      await ad.load();
    } catch (e) {
      debugPrint('${AdsInit.logTag}: banner load threw $e');
    }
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
