import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Uygulama genelinde geçiş (Interstitial) reklamlarını yöneten singleton servis.
///
/// 5 dakikalık zaman bazlı gösterim kontrolü yapar:
/// - Son gösterimden bu yana 5 dakika geçmediyse reklam gösterilmez.
/// - 5 dakika dolduysa ve bir ekran geçişi olduğunda reklam gösterilir.
/// - Reklam gösterildikten sonra otomatik olarak yeni reklam yüklenir.
class InterstitialAdService {
  // ─── Singleton ─────────────────────────────────────────────────────────────
  static final InterstitialAdService _instance = InterstitialAdService._internal();
  factory InterstitialAdService() => _instance;
  InterstitialAdService._internal();

  // ─── State ─────────────────────────────────────────────────────────────────
  InterstitialAd? _interstitialAd;
  bool _isAdLoaded = false;
  DateTime _lastAdShowTime = DateTime.fromMillisecondsSinceEpoch(0); // epoch → ilk geçişte göster

  /// Reklam gösterimleri arası minimum süre: 5 dakika
  static const Duration _adInterval = Duration(minutes: 5);

  // ─── Ad Unit IDs ───────────────────────────────────────────────────────────
  /// Geliştirme ortamı: Google resmi test Interstitial ID'leri
  /// Canlıya çıkarken bu ID'leri AdMob panelinizdeki gerçek ID'ler ile değiştirin.
  static String get _adUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-1880503335789881/9587460067'; // Android test interstitial
    } else if (Platform.isIOS) {
      return 'ca-app-pub-1880503335789881/9587460067'; // iOS test interstitial
    }
    return '';
  }

  // ─── Public API ────────────────────────────────────────────────────────────

  /// Reklamı yükle. Uygulama başlatıldığında veya bir reklam gösterildikten sonra çağrılır.
  void loadAd() {
    if (_isAdLoaded) return; // Zaten yüklü bir reklam varsa tekrar yükleme

    InterstitialAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isAdLoaded = true;
          debugPrint('Interstitial reklam başarıyla yüklendi.');

          // Reklam kapandığında yeni reklam yükle
          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('Interstitial reklam kapatıldı, yenisi yükleniyor...');
              ad.dispose();
              _interstitialAd = null;
              _isAdLoaded = false;
              loadAd(); // Sonraki gösterim için yeni reklam yükle
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('Interstitial reklam gösterilemedi: ${error.message}');
              ad.dispose();
              _interstitialAd = null;
              _isAdLoaded = false;
              loadAd(); // Tekrar dene
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial reklam yüklenemedi: ${error.message}');
          _isAdLoaded = false;
        },
      ),
    );
  }

  /// Ekran geçişinde çağrılır.
  /// 5 dakika geçtiyse ve reklam yüklüyse gösterir; aksi halde hiçbir şey yapmaz.
  void tryShowAd() {
    final now = DateTime.now();
    final elapsed = now.difference(_lastAdShowTime);

    // 5 dakika dolmadıysa gösterme
    if (elapsed < _adInterval) {
      debugPrint(
        'Interstitial: Henüz ${_adInterval.inMinutes - elapsed.inMinutes} dk kaldı, reklam gösterilmiyor.',
      );
      return;
    }

    // Reklam yüklü değilse gösterme, ama yüklemeyi dene
    if (!_isAdLoaded || _interstitialAd == null) {
      debugPrint('Interstitial: Reklam henüz yüklenmedi, yükleme başlatılıyor...');
      loadAd();
      return;
    }

    // Reklamı göster ve zamanı güncelle
    _interstitialAd!.show();
    _lastAdShowTime = now;
    _isAdLoaded = false;
    debugPrint('Interstitial reklam gösterildi. Sonraki gösterim en erken: ${now.add(_adInterval)}');
  }

  /// Servisi temizle (opsiyonel, uygulama kapanırken)
  void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _isAdLoaded = false;
  }
}
