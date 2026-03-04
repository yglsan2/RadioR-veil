import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../core/feature_flags.dart';
import '../../core/app_theme.dart';
import '../services/ad_service.dart';

/// Bannière pub affichée uniquement en version gratuite (si [FeatureFlags.isPremium] est false).
class AdBannerWidget extends StatefulWidget {
  const AdBannerWidget({super.key});

  @override
  State<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends State<AdBannerWidget> {
  BannerAd? _banner;
  bool _isPremium = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _checkPremiumAndLoad();
  }

  Future<void> _checkPremiumAndLoad() async {
    try {
      final premium = await FeatureFlags.isPremium;
      if (!mounted) return;
      setState(() => _isPremium = premium);
      if (premium) return;
      _banner = BannerAd(
        adUnitId: AdService.androidBannerUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (_, e) {
            if (mounted) setState(() => _loaded = false);
          },
        ),
      );
      _banner?.load();
    } catch (_) {
      // Linux / plateformes sans AdMob : pas de bannière
      if (mounted) setState(() => _loaded = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isPremium || !_loaded || _banner == null) return const SizedBox.shrink();
    return Container(
      alignment: Alignment.center,
      width: _banner!.size.width.toDouble(),
      height: _banner!.size.height.toDouble(),
      color: AppTheme.surfaceCard,
      child: AdWidget(ad: _banner!),
    );
  }
}
