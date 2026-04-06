import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'src/app.dart';
import 'src/shared/services/notification_service.dart';
import 'src/shared/services/fcm_service.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'src/shared/widgets/interstitial_ad_service.dart';

/// Top-level background message handler (MUST be top-level function)
/// Uygulama tamamen KAPALI (terminated) iken gelen FCM mesajlarını işler.
/// Android bu mesajı otomatik olarak system tray'de gösterir.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('🔕 Background FCM mesajı geldi: ${message.notification?.title}');
  // Android, notification payload'lu mesajları otomatik gösterir.
  // Data-only mesajlar için burada işleme yapılabilir.
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    print('DEBUG: Initializing Firebase...');
    tz.initializeTimeZones();
    final options = DefaultFirebaseOptions.currentPlatform;
    print('DEBUG: Using options: apiKey=${options.apiKey}, appId=${options.appId}, projectId=${options.projectId}');
    
    await Firebase.initializeApp(
      options: options,
    );
    print('DEBUG: Firebase Initialized successfully.');

    // Uygulama başlatıldığında mevcut oturumu sonlandır
    await FirebaseAuth.instance.signOut();
  } catch (e) {
    print('DEBUG: Firebase Initialization Failed: $e');
  }

  // FCM Background handler kaydet (Firebase init'ten sonra, runApp'ten önce)
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Initialize Notification Service (local bildirimler için)
  await NotificationService().initialize();

  // Initialize FCM Service (push bildirimler için)
  await FcmService().initialize();

  // Initialize Google Mobile Ads SDK
  await MobileAds.instance.initialize();

  // Interstitial reklamı ön yükle
  InterstitialAdService().loadAd();

  runApp(const ProviderScope(child: PetiApp()));
}
