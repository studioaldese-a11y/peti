import 'package:flutter/material.dart';
import '../shared/widgets/interstitial_ad_service.dart';

/// GoRouter ekran geçişlerini dinleyen NavigatorObserver.
///
/// Her yeni sayfa açıldığında [InterstitialAdService.tryShowAd] çağrılır.
/// Servis kendi içinde 5 dakikalık süre kontrolünü yapar;
/// süre dolmadıysa reklam gösterilmez.
class AdNavigationObserver extends NavigatorObserver {
  final InterstitialAdService _adService = InterstitialAdService();

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);

    // İlk açılış (previousRoute == null) veya dialog/bottomsheet'leri atla
    if (previousRoute == null) return;
    if (route is PopupRoute) return;

    debugPrint('AdNavigationObserver: Sayfa geçişi algılandı → ${route.settings.name}');
    _adService.tryShowAd();
  }
}
