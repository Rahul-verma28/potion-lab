import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Store product IDs. These must match the products created in Google Play
/// Console and App Store Connect.
class ProductIds {
  ProductIds._();
  static const removeAds = 'potion_lab.remove_ads';
  static const coinsSmall = 'potion_lab.coins_small';
  static const coinsMedium = 'potion_lab.coins_medium';
  static const coinsLarge = 'potion_lab.coins_large';
  static const starterPack = 'potion_lab.starter_pack';

  static const all = [removeAds, coinsSmall, coinsMedium, coinsLarge, starterPack];

  /// Coins granted by each consumable pack (assumed amounts, see CHANGELOG).
  static const coinAmounts = {
    coinsSmall: 500,
    coinsMedium: 1200,
    coinsLarge: 3000,
    starterPack: 1000,
  };
}

/// What a purchase grants in the game, applied by the caller.
class PurchaseGrant {
  const PurchaseGrant({this.coins = 0, this.removeAds = false, this.theme});
  final int coins;
  final bool removeAds;
  final String? theme;
}

/// Store access. Prices always come from the store (spec: no hard-coded prices).
abstract class PurchaseService extends ChangeNotifier {
  /// Store price string for [productId] in the player's currency, or null when
  /// the store has not returned it (offline, or not configured yet).
  String? priceOf(String productId);

  bool get removeAdsOwned;

  Future<void> start();

  /// Starts a purchase. Grants arrive through [onGrant].
  Future<void> buy(String productId);

  /// Re-applies earlier non-consumable purchases (required by the store rules).
  Future<void> restore();

  set onGrant(void Function(PurchaseGrant grant, String productId)? handler);
}

class StorePurchaseService extends PurchaseService {
  static const _kRemoveAds = 'remove_ads_owned';

  final InAppPurchase _iap = InAppPurchase.instance;
  final Map<String, ProductDetails> _products = {};
  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool _removeAds = false;
  void Function(PurchaseGrant, String)? _onGrant;

  @override
  set onGrant(void Function(PurchaseGrant, String)? handler) => _onGrant = handler;

  @override
  bool get removeAdsOwned => _removeAds;

  @override
  String? priceOf(String productId) => _products[productId]?.price;

  @override
  Future<void> start() async {
    final prefs = await SharedPreferences.getInstance();
    _removeAds = prefs.getBool(_kRemoveAds) ?? false;
    if (!await _iap.isAvailable()) {
      notifyListeners();
      return;
    }
    _sub ??= _iap.purchaseStream.listen(_onPurchases);
    final response = await _iap.queryProductDetails(ProductIds.all.toSet());
    for (final p in response.productDetails) {
      _products[p.id] = p;
    }
    notifyListeners();
  }

  @override
  Future<void> buy(String productId) async {
    final product = _products[productId];
    if (product == null) return;
    final param = PurchaseParam(productDetails: product);
    if (productId == ProductIds.removeAds || productId == ProductIds.starterPack) {
      // Non-consumable: buy once; restore brings it back on a new device.
      await _iap.buyNonConsumable(purchaseParam: param);
    } else {
      await _iap.buyConsumable(purchaseParam: param, autoConsume: true);
    }
  }

  @override
  Future<void> restore() async {
    await _iap.restorePurchases();
  }

  Future<void> _onPurchases(List<PurchaseDetails> updates) async {
    for (final p in updates) {
      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        // A restore re-applies ownership only, never coins again.
        final restored = p.status == PurchaseStatus.restored;
        final grant = _grantFor(p.productID, restored: restored);
        if (p.productID == ProductIds.removeAds) {
          _removeAds = true;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(_kRemoveAds, true);
          notifyListeners();
        }
        _onGrant?.call(grant, p.productID);
      }
      if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
      }
    }
  }

  PurchaseGrant _grantFor(String id, {required bool restored}) {
    return PurchaseGrant(
      coins: restored ? 0 : (ProductIds.coinAmounts[id] ?? 0),
      removeAds: id == ProductIds.removeAds,
      theme: id == ProductIds.starterPack ? 'crystal_gems' : null,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

/// Test double: records purchases without touching a store.
class FakePurchaseService extends PurchaseService {
  final Map<String, String> prices = {};
  bool _removeAds = false;
  final List<String> bought = [];
  void Function(PurchaseGrant, String)? _onGrant;

  @override
  set onGrant(void Function(PurchaseGrant, String)? handler) => _onGrant = handler;

  @override
  bool get removeAdsOwned => _removeAds;

  @override
  String? priceOf(String productId) => prices[productId];

  @override
  Future<void> start() async {}

  @override
  Future<void> buy(String productId) async {
    bought.add(productId);
    if (productId == ProductIds.removeAds) _removeAds = true;
    _onGrant?.call(
      PurchaseGrant(
        coins: ProductIds.coinAmounts[productId] ?? 0,
        removeAds: productId == ProductIds.removeAds,
      ),
      productId,
    );
  }

  @override
  Future<void> restore() async {}
}
