import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  // Pesan yang memiliki payload notification akan ditampilkan otomatis
  // oleh Android ketika aplikasi berada di background atau terminated.
  //
  // Jangan menaruh logika UI di fungsi background ini.
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    'setorin_general',
    'Notifikasi Setor.in',
    description: 'Notifikasi transaksi dan informasi akun Setor.in',
    importance: Importance.high,
  );

  bool _initialized = false;

  Future<void> initialize() async {
    if (kIsWeb || _initialized) {
      return;
    }

    _initialized = true;

    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const iosSettings = DarwinInitializationSettings();

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(_channel);

    await _requestPermission();

    FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
    );

    FirebaseMessaging.instance.onTokenRefresh.listen(
      _sendTokenToServer,
    );
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
    );

    if (settings.authorizationStatus ==
        AuthorizationStatus.denied) {
      return;
    }

    if (Platform.isIOS) {
      await _messaging.getAPNSToken();
    }
  }

  Future<void> syncCurrentToken() async {
    if (kIsWeb) {
      return;
    }

    try {
      final token = await _messaging.getToken();

      if (token == null || token.isEmpty) {
        return;
      }

      await _sendTokenToServer(token);
    } catch (_) {
      // Kegagalan sinkronisasi token tidak boleh membuat login gagal.
    }
  }

  Future<void> _sendTokenToServer(String token) async {
    if (kIsWeb) {
      return;
    }

    try {
      await ApiService().registerFcmToken(
        token: token,
        platform: Platform.isIOS ? 'ios' : 'android',
      );
    } catch (_) {
      // Token akan dicoba lagi saat login atau refresh token berikutnya.
    }
  }

  Future<void> _showForegroundNotification(
    RemoteMessage message,
  ) async {
    final notification = message.notification;

    if (notification == null) {
      return;
    }

    await _localNotifications.show(
      id: message.hashCode,
      title: notification.title ?? 'Setor.in',
      body: notification.body ?? '',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'setorin_general',
          'Notifikasi Setor.in',
          channelDescription:
              'Notifikasi transaksi dan informasi akun Setor.in',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: message.data['type']?.toString(),
    );
  }
}