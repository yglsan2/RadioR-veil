import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../core/feature_flags.dart';
import '../widgets/app_bar_logo.dart';
import '../premium/services/premium_purchase_service.dart';

/// Écran « Passer en Premium » : avantages, achat et restauration.
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  final _purchaseService = PremiumPurchaseService();
  bool _isPremium = false;
  bool _loading = true;
  bool _purchasing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _purchaseService.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final premium = await FeatureFlags.isPremium;
      await _purchaseService.loadProducts();
      if (!mounted) return;
      setState(() {
        _isPremium = premium;
        _loading = false;
        if (!premium && _purchaseService.premiumProduct == null) {
          _error = 'Boutique indisponible sur cet appareil. Sur Android, installez l\'app depuis le Play Store pour acheter MeloClock Premium.';
        }
      });
    } catch (e, _) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Impossible de charger la boutique. (Code: ${e.runtimeType})';
      });
    }
  }

  Future<void> _buy() async {
    setState(() {
      _purchasing = true;
      _error = null;
    });
    final ok = await _purchaseService.buyPremium();
    if (!mounted) return;
    setState(() => _purchasing = false);
    if (!ok) {
      setState(() => _error = 'Impossible de lancer l\'achat. Vérifiez la boutique.');
      return;
    }
    // Le déblocage se fait via purchaseStream dans le service ; on rafraîchit après un court délai.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    final nowPremium = await FeatureFlags.isPremium;
    if (mounted) setState(() => _isPremium = nowPremium);
  }

  Future<void> _restore() async {
    setState(() {
      _purchasing = true;
      _error = null;
    });
    await _purchaseService.restorePurchases();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final premium = await FeatureFlags.isPremium;
    if (!mounted) return;
    setState(() {
      _isPremium = premium;
      _purchasing = false;
      if (!premium) _error = 'Aucun achat à restaurer.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                title: const AppBarLogo(),
                backgroundColor: Colors.transparent,
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPaddingH, vertical: 16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (_loading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_isPremium) ...[
                      _Card(
                        child: Column(
                          children: [
                            Icon(Icons.workspace_premium_rounded, size: 56, color: AppTheme.primary),
                            const SizedBox(height: 12),
                            Text(
                              'Vous avez la version Premium',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Toutes les fonctionnalités sont débloquées, sans publicité.',
                              style: TextStyle(fontSize: 14, color: AppTheme.onSurfaceVariant),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      _Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Débloquez tout',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.onSurface),
                            ),
                            const SizedBox(height: 12),
                            _Bullet('Réveil musical intelligent (génération MIDI en temps réel)'),
                            _Bullet('Statistiques et suggestions personnalisées'),
                            _Bullet('Puzzle rythmique pour arrêter le réveil'),
                            _Bullet('Aucune publicité'),
                            _Bullet('Tout le reste de l\'app, comme en version gratuite'),
                          ],
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: TextStyle(color: AppTheme.destructive, fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (_purchaseService.premiumProduct != null) ...[
                        FilledButton(
                          onPressed: _purchasing ? null : _buy,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          child: _purchasing
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(
                                  _purchaseService.premiumProduct!.price.isEmpty
                                      ? 'Acheter MeloClock Premium'
                                      : 'Acheter — ${_purchaseService.premiumProduct!.price}',
                                  style: const TextStyle(fontSize: 17),
                                ),
                        ),
                      ] else if (!_loading) ...[
                        Text(
                          'L\'achat in-app est disponible sur Android (Play Store). Configurez le produit dans Google Play Console.',
                          style: TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _purchasing ? null : _restore,
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        child: const Text('Restaurer mes achats'),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Un seul achat, déblocage permanent. Inclut toutes les mises à jour MeloClock Pro.',
                        style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceMuted),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_rounded, size: 20, color: AppTheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 14, color: AppTheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
