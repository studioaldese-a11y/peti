import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'notification_service.dart';

class FcmService {
  static final FcmService _instance = FcmService._internal();
  factory FcmService() => _instance;
  FcmService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// FCM servisini başlat
  Future<void> initialize() async {
    // 1. Bildirim izni iste (iOS + Android 13+)
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    print('🔔 FCM izin durumu: ${settings.authorizationStatus}');

    // 2. FCM Token al ve Firestore'a kaydet
    final token = await _messaging.getToken();
    print('🔑 FCM Token: $token');
    if (token != null) {
      await _saveFcmToken(token);
    }

    // 3. Token yenilendiğinde otomatik güncelle
    _messaging.onTokenRefresh.listen((newToken) async {
      print('🔄 FCM Token yenilendi: $newToken');
      await _saveFcmToken(newToken);
    });

    // 4. Uygulama AÇIKKEN gelen FCM mesajlarını dinle
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('📩 Foreground FCM mesajı geldi!');
      print('  Title: ${message.notification?.title}');
      print('  Body: ${message.notification?.body}');
      print('  Data: ${message.data}');

      // Foreground'da bildirim göster (Android otomatik göstermez)
      _showFcmNotification(message);
    });

    // 5. Bildirime tıklanınca (uygulama arka plandayken)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('👆 Bildirime tıklandı (background): ${message.data}');
      // İleride: bildirime tıklayınca ilgili sayfaya yönlendirme
    });

    // 6. Uygulama KAPALI iken gelen bildirime tıklanırsa
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      print('🚀 Uygulama kapalıyken bildirime tıklandı: ${initialMessage.data}');
    }

    print('✅ FCM Service başlatıldı!');
  }

  /// FCM Token'ı Firestore'a kaydet
  Future<void> _saveFcmToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print('⚠️ FCM Token kaydedilemedi: kullanıcı giriş yapmamış');
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'fcmToken': token}, SetOptions(merge: true));
      print('✅ FCM Token Firestore\'a kaydedildi');
    } catch (e) {
      print('❌ FCM Token kaydetme hatası: $e');
    }
  }

  /// Login sonrası FCM token'ı güncelle
  Future<void> updateTokenAfterLogin() async {
    final token = await _messaging.getToken();
    if (token != null) {
      await _saveFcmToken(token);
    }
  }

  /// Foreground'da FCM mesajını local notification olarak göster
  void _showFcmNotification(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    NotificationService().showInstantNotification(
      id: message.hashCode,
      title: notification.title ?? 'Peti Bildirim',
      body: notification.body ?? '',
    );
  }
}
