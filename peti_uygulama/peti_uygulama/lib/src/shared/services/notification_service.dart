import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart' as fln;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final fln.FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      fln.FlutterLocalNotificationsPlugin();

  // Aktif timer'ları tut (uygulama açıkken çalışır)
  final Map<int, Timer> _activeTimers = {};

  Future<void> initialize() async {
    tz.initializeTimeZones();
    
    // Türkiye saat dilimini ayarla
    final turkey = tz.getLocation('Europe/Istanbul');
    tz.setLocalLocation(turkey);
    
    print('Timezone ayarlandı: Europe/Istanbul');
    print('Şu anki lokal zaman: ${tz.TZDateTime.now(tz.local)}');

    // Android 8.0+ için Notification Channel OLUŞTUR (ZORUNLU!)
    const androidChannel = fln.AndroidNotificationChannel(
      'health_tracker_channel',
      'Health Tracker Notifications',
      description: 'Notifications for health events',
      importance: fln.Importance.max,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    final androidPlugin = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            fln.AndroidFlutterLocalNotificationsPlugin>();

    // Channel'ı Android sistemine kaydet
    await androidPlugin?.createNotificationChannel(androidChannel);
    
    print('✅ Notification channel oluşturuldu: ${androidChannel.id}');

    const fln.AndroidInitializationSettings initializationSettingsAndroid =
        fln.AndroidInitializationSettings('@mipmap/ic_launcher');

    const fln.InitializationSettings initializationSettings = fln.InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
    );
    
    // Bildirim izni iste (Android 13+)
    final notifGranted = await androidPlugin?.requestNotificationsPermission();
    print('Bildirim izni durumu: $notifGranted');

    // Exact alarm izni iste (Android 12+)
    final exactAlarmGranted = await androidPlugin?.requestExactAlarmsPermission();
    print('Exact alarm izni durumu: $exactAlarmGranted');
    
    print('NotificationService başlatıldı!');
  }

  /// Anında bildirim göster
  Future<void> showInstantNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      fln.NotificationDetails(
        android: fln.AndroidNotificationDetails(
          'health_tracker_channel',
          'Health Tracker Notifications',
          channelDescription: 'Notifications for health events',
          importance: fln.Importance.max,
          priority: fln.Priority.high,
          playSound: true,
          enableVibration: true,
          styleInformation: fln.BigTextStyleInformation(body),
        ),
      ),
    );
    print('✅ Anlık bildirim gösterildi! ID: $id');
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? petName,
    String? categoryLabel,
    String? notes,
  }) async {
    // Kişiselleştirilmiş bildirim mesajı oluştur
    String notificationTitle = title;
    String notificationBody = body;

    if (petName != null && categoryLabel != null) {
      notificationTitle = '🐾 Hatırlatıcı: $title';
      final notesText = (notes != null && notes.isNotEmpty) ? notes : 'Not yok';
      notificationBody =
          'Hey! Bugün $petName ile $title yapma günü! 🦴 $categoryLabel listendeki bu görevi tamamlamak harika hissettirecek. Notun: $notesText';
    }

    // Kalan süreyi hesapla
    final difference = scheduledDate.difference(DateTime.now());
    
    print('=== NOTIFICATION SERVICE ===');
    print('Gelen scheduledDate: $scheduledDate');
    print('Şu an (DateTime): ${DateTime.now()}');
    print('Fark: ${difference.inSeconds} saniye');
    print('Bildirim ID: $id');
    print('Başlık: $notificationTitle');
    print('Gövde: $notificationBody');

    // ── STRATEJI 1: zonedSchedule (arka plan için) ──
    try {
      final now = tz.TZDateTime.now(tz.local);
      final tzDateTime = now.add(difference);
      
      print('TZDateTime hedef: $tzDateTime');

      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        notificationTitle,
        notificationBody,
        tzDateTime,
        fln.NotificationDetails(
          android: fln.AndroidNotificationDetails(
            'health_tracker_channel',
            'Health Tracker Notifications',
            channelDescription: 'Notifications for health events',
            importance: fln.Importance.max,
            priority: fln.Priority.high,
            playSound: true,
            enableVibration: true,
            styleInformation: fln.BigTextStyleInformation(notificationBody),
          ),
        ),
        androidScheduleMode: fln.AndroidScheduleMode.alarmClock,
      );
      
      print('✅ zonedSchedule (alarmClock) zamanlandı!');
    } catch (e) {
      print('❌ zonedSchedule hatası: $e');
    }

    // ── STRATEJI 2: Dart Timer (uygulama açıkken garanti) ──
    if (difference.inSeconds > 0) {
      // Eski timer varsa iptal et
      _activeTimers[id]?.cancel();
      
      _activeTimers[id] = Timer(difference, () async {
        print('⏰ Timer tetiklendi! ID: $id');
        await showInstantNotification(
          id: id,
          title: notificationTitle,
          body: notificationBody,
        );
        _activeTimers.remove(id);
      });
      
      print('✅ Dart Timer da kuruldu (${difference.inSeconds} saniye sonra)');
    }
  }

  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
    _activeTimers[id]?.cancel();
    _activeTimers.remove(id);
  }
}