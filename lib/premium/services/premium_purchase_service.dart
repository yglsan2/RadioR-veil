import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../../core/constants.dart';
import '../../core/feature_flags.dart';
import '../../core/app_logger.dart';

/// Service d'achat in-app pour débloquer la version Premium (achat non consommable).
///
/// Après achat réussi ou restauration, [FeatureFlags.setPremium] est appelé.
/// À configurer : produit [AppConstants.iapProductIdPremium] dans Google Play Console.
/// Sur plateformes sans boutique (ex. Linux), les appels échouent proprement (pas d'exception).
class PremiumPurchaseService {
  PremiumPurchaseService();

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  ProductDetails? _premiumProduct;
  bool _listening = false;

  void _ensureListening() {
    if (_listening) return;
    try {
      _subscription = InAppPurchase.instance.purchaseStream.listen(
        _onPurchaseUpdate,
        onDone: () => _subscription?.cancel(),
        onError: (e) => AppLogger.warning('PremiumPurchaseService.purchaseStream', e),
      );
      _listening = true;
    } catch (e, st) {
      AppLogger.warning('PremiumPurchaseService._ensureListening', e);
      AppLogger.debug('PremiumPurchaseService stack', st);
    }
  }

  /// Indique si la boutique in-app est disponible.
  Future<bool> get isAvailable async {
    try {
      return await InAppPurchase.instance.isAvailable();
    } catch (e) {
      AppLogger.warning('PremiumPurchaseService.isAvailable', e);
      return false;
    }
  }

  /// Détails du produit Premium (null si non chargé ou indisponible).
  ProductDetails? get premiumProduct => _premiumProduct;

  /// Charge les détails du produit Premium. À appeler avant [buyPremium].
  /// Retourne false si la boutique est indisponible (ex. émulateur, Linux) ou non configurée.
  Future<bool> loadProducts() async {
    try {
      _ensureListening();
      if (!await isAvailable) return false;
      final response = await InAppPurchase.instance.queryProductDetails(
        <String>{AppConstants.iapProductIdPremium},
      );
      if (response.notFoundIDs.isNotEmpty) {
        AppLogger.warning('PremiumPurchaseService.loadProducts', 'notFound: ${response.notFoundIDs}');
      }
      _premiumProduct = response.productDetails.isEmpty ? null : response.productDetails.first;
      return _premiumProduct != null;
    } catch (e, st) {
      AppLogger.error('PremiumPurchaseService.loadProducts failed', e, st);
      return false;
    }
  }

  /// Lance l'achat Premium. Les mises à jour arrivent via [purchaseStream] puis [ _onPurchaseUpdate].
  Future<bool> buyPremium() async {
    final product = _premiumProduct ?? (await loadProducts() ? _premiumProduct : null);
    if (product == null) return false;
    try {
      final param = PurchaseParam(productDetails: product);
      return await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
    } catch (e, st) {
      AppLogger.error('PremiumPurchaseService.buyPremium failed', e, st);
      return false;
    }
  }

  /// Restaure les achats (ex. nouvel appareil). Si Premium était acheté, [FeatureFlags.setPremium(true)] sera appelé.
  Future<void> restorePurchases() async {
    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (e, st) {
      AppLogger.error('PremiumPurchaseService.restorePurchases failed', e, st);
    }
  }

  void _onPurchaseUpdate(List<PurchaseDetails> purchases) {
    try {
      for (final purchase in purchases) {
        if (purchase.productID != AppConstants.iapProductIdPremium) continue;
        switch (purchase.status) {
          case PurchaseStatus.pending:
            break;
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            _deliverPremium();
            if (purchase.pendingCompletePurchase) {
              InAppPurchase.instance.completePurchase(purchase);
            }
            break;
          case PurchaseStatus.error:
            AppLogger.warning('PremiumPurchaseService purchase error', purchase.error);
            break;
          case PurchaseStatus.canceled:
            break;
        }
      }
    } catch (e, st) {
      AppLogger.warning('PremiumPurchaseService._onPurchaseUpdate', e);
      AppLogger.debug('PremiumPurchaseService stack', st);
    }
  }

  Future<void> _deliverPremium() async {
    await FeatureFlags.setPremium(true);
    AppLogger.info('PremiumPurchaseService', 'Premium débloqué');
  }

  /// À appeler au démontage (ex. écran Premium) pour éviter fuites.
  void dispose() {
    _subscription?.cancel();
  }
}
