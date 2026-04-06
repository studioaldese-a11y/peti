// TEMPORARILY DISABLED - Re-enable when adding monetization features
// This file requires in_app_purchase package which is currently commented out

/*
import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/iap_config.dart';

/// Service for managing in-app purchases
class IAPService {
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  
  List<ProductDetails> _products = [];
  bool _isAvailable = false;

  /// Initialize IAP
  Future<void> initialize() async {
    _isAvailable = await _iap.isAvailable();
    
    if (!_isAvailable) {
      return;
    }

    // Load products
    await _loadProducts();

    // Listen to purchase updates
    _subscription = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (error) {
        // Handle error
      },
    );
  }

  /// Load available products
  Future<void> _loadProducts() async {
    final ProductDetailsResponse response = await _iap.queryProductDetails(
      IAPConfig.allProductIds.toSet(),
    );

    if (response.error != null) {
      throw Exception('Failed to load products: ${response.error}');
    }

    _products = response.productDetails;
  }

  /// Get all available products
  List<ProductDetails> get products => _products;

  /// Get product by ID
  ProductDetails? getProduct(String productId) {
    try {
      return _products.firstWhere((product) => product.id == productId);
    } catch (e) {
      return null;
    }
  }

  /// Purchase a product
  Future<void> purchaseProduct(ProductDetails product) async {
    final PurchaseParam purchaseParam = PurchaseParam(productDetails: product);
    
    if (IAPConfig.isCoinPack(product.id)) {
      // Consumable purchase (coin packs)
      await _iap.buyConsumable(purchaseParam: purchaseParam);
    } else {
      // Non-consumable purchase (cosmetics)
      await _iap.buyNonConsumable(purchaseParam: purchaseParam);
    }
  }

  /// Handle purchase updates
  void _onPurchaseUpdate(List<PurchaseDetails> purchaseDetailsList) {
    for (final purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        // Show pending UI
      } else if (purchaseDetails.status == PurchaseStatus.error) {
        // Handle error
      } else if (purchaseDetails.status == PurchaseStatus.purchased ||
          purchaseDetails.status == PurchaseStatus.restored) {
        // Verify and deliver purchase
        _verifyAndDeliverPurchase(purchaseDetails);
      }

      // Complete purchase
      if (purchaseDetails.pendingCompletePurchase) {
        _iap.completePurchase(purchaseDetails);
      }
    }
  }

  /// Verify and deliver purchase
  /// In a real app, this should verify with your backend
  Future<void> _verifyAndDeliverPurchase(PurchaseDetails purchaseDetails) async {
    // TODO: Verify purchase with backend
    // TODO: Deliver coins or cosmetics to user
    // This will be handled by the presentation layer controller
  }

  /// Restore purchases (for non-consumable items)
  Future<void> restorePurchases() async {
    await _iap.restorePurchases();
  }

  /// Check if IAP is available
  bool get isAvailable => _isAvailable;

  /// Dispose
  void dispose() {
    _subscription?.cancel();
  }
}

// Provider
final iapServiceProvider = Provider<IAPService>((ref) {
  final service = IAPService();
  ref.onDispose(() => service.dispose());
  return service;
});

// Provider for available products
final iapProductsProvider = FutureProvider<List<ProductDetails>>((ref) async {
  final service = ref.watch(iapServiceProvider);
  // Wait a bit for initialization
  await Future.delayed(const Duration(seconds: 1));
  return service.products;
});
*/
