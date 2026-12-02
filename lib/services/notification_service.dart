import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint(
    "[PushNotificationService] Handling background FCM message: ${message.messageId}",
  );

  await PushNotificationService().showLocalNotification(
    id: PushNotificationService.buildNotificationId(
      message.messageId ?? message.sentTime?.toIso8601String(),
    ),
    title: PushNotificationService.resolveNotificationTitle(
      title: message.notification?.title,
      body: message.notification?.body ?? 'Anda memiliki notifikasi baru',
    ),
    body:
        message.notification?.body ?? 'Buka aplikasi untuk melihat detailnya.',
    payload: message.data.isNotEmpty
        ? message.data.toString()
        : message.messageId,
  );
}

class PushNotificationService {
  static final PushNotificationService _instance =
      PushNotificationService._internal();

  factory PushNotificationService() => _instance;

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  PushNotificationService._internal();

  static const String channelId = 'carofee_high_importance_channel';
  static const String channelName = 'Notifikasi Carofee';
  static const String channelDescription =
      'Channel untuk notifikasi retur, pengingat kadaluwarsa, dan update penting';

  static String resolveNotificationTitle({
    String? title,
    required String body,
  }) {
    final cleanedTitle = title?.trim() ?? '';
    final cleanedBody = body.trim();

    if (cleanedTitle.isNotEmpty) {
      return cleanedTitle;
    }

    if (cleanedBody.isNotEmpty) {
      return cleanedBody;
    }

    return 'Notifikasi Carofee';
  }

  static int buildNotificationId(String? rawValue) {
    final value = rawValue ?? DateTime.now().millisecondsSinceEpoch.toString();
    var hash = 0;

    for (final codeUnit in value.codeUnits) {
      hash = ((hash << 5) - hash + codeUnit) & 0x7fffffff;
    }

    return hash.abs() % 1000000;
  }

  Future<void> initialize({bool isForeground = true}) async {
    if (_initialized) return;

    try {
      // 1. Initialize Firebase if in background isolate
      if (!isForeground && Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      // 2. Initialize Flutter Local Notifications
      const androidSettings = AndroidInitializationSettings(
        'launcher_icon',
      );
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initializationSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (details) {
          debugPrint(
            '[PushNotificationService] Notification tapped: ${details.payload}',
          );
        },
      );

      const androidChannel = AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.max,
        playSound: true,
      );

      final androidImplementation = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidImplementation != null) {
        await androidImplementation.createNotificationChannel(androidChannel);
      }

      // 3. Setup FCM configuration only if in foreground (main app)
      if (isForeground) {
        final settings = await _fcm.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );

        debugPrint(
          '[PushNotificationService] Permission status: ${settings.authorizationStatus}',
        );

        await _fcm.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

        if (androidImplementation != null) {
          await androidImplementation.requestNotificationsPermission();
        }

        FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler,
        );
        FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
        FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedMessage);

        final initialMessage = await _fcm.getInitialMessage();
        if (initialMessage != null) {
          _handleOpenedMessage(initialMessage);
        }
      }

      _initialized = true;
      debugPrint(
        '[PushNotificationService] FCM & Local Notifications initialized successfully (isForeground: $isForeground)',
      );
    } catch (e) {
      debugPrint('[PushNotificationService] Initialization error: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint(
      '[PushNotificationService] Foreground FCM message received: ${message.notification?.title}',
    );

    final title = resolveNotificationTitle(
      title: message.notification?.title,
      body: message.notification?.body ?? 'Anda memiliki notifikasi baru',
    );

    showLocalNotification(
      id: buildNotificationId(
        message.messageId ?? message.sentTime?.toIso8601String(),
      ),
      title: title,
      body:
          message.notification?.body ??
          'Buka aplikasi untuk melihat detailnya.',
      payload: message.data.isNotEmpty
          ? message.data.toString()
          : message.messageId,
    );
  }

  void _handleOpenedMessage(RemoteMessage message) {
    debugPrint(
      '[PushNotificationService] App opened from notification: ${message.messageId}',
    );
  }

  Future<void> showLocalNotification({
    int? id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      if (!_initialized) {
        await initialize(isForeground: false);
      }

      final notificationId =
          id ?? buildNotificationId(payload ?? '$title|$body');
      final finalTitle = resolveNotificationTitle(title: title, body: body);
      final finalBody = body.trim().isNotEmpty
          ? body
          : 'Silakan buka aplikasi untuk detailnya.';

      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        id: notificationId,
        title: finalTitle,
        body: finalBody,
        payload: payload,
        notificationDetails: platformDetails,
      );
    } catch (e) {
      debugPrint(
        '[PushNotificationService] Error showing local notification: $e',
      );
    }
  }
}

