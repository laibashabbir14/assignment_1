
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class OrderNotifier {
  // Notification channel ID
  static const String _channelId = 'orders';

  // Notification plugin
  static final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  // Android notification implementation
  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  // STEP 1: Initialize notifications
  static Future<void> init() async {
    if (kIsWeb) return;

    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await _plugin.initialize(
      settings: settings,
    );

    // Create notification channel
    await _android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        'Orders',
        description: 'Updates about your orders',
        importance: Importance.defaultImportance,
      ),
    );

    debugPrint('Order notifications initialized');
  }

  // STEP 2: Request notification permission
  static Future<void> askPermission() async {
    if (kIsWeb) return;

    try {
      await _android?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Permission error: $e');
    }
  }

  // STEP 3: Show order notification
  static Future<void> show(String orderId) async {
    if (kIsWeb) return;

    try {
      // Check notification permission
      final bool allowed =
          await _android?.areNotificationsEnabled() ?? true;

      if (!allowed) {
        debugPrint('Notifications are disabled');
        return;
      }

      // Notification design and details
      const NotificationDetails notificationDetails =
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Orders',
          channelDescription: 'Updates about your orders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
          autoCancel: true,
        ),
      );

      // Display notification
      await _plugin.show(
        id: 1001,
        title: 'Order placed',
        body: 'Order $orderId: delivery in 3–5 days.',
        notificationDetails: notificationDetails,
      );

      debugPrint('Order notification displayed');
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }
}
