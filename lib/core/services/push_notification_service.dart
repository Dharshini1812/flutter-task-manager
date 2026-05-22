import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import 'local_notification_service.dart';

class PushNotificationService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  static Future<void> init() async {
    // Request permissions
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // Get token
      // String? token = await _fcm.getToken();
      // print("FCM Token: $token");
      // In real app, send token to server
    }

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        LocalNotificationService.showNotification(
          id: message.hashCode,
          title: message.notification!.title ?? '',
          body: message.notification!.body ?? '',
          payload: message.data['type'],
        );
      }
    });

    // Handle background/terminated state taps
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationClick);
    
    // Initial message if app was terminated
    RemoteMessage? initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationClick(initialMessage);
    }
  }

  static void _handleNotificationClick(RemoteMessage message) {
    final type = message.data['type'];
    final taskId = message.data['taskId'];

    switch (type) {
      case 'task_reminder':
        if (taskId != null) {
          Get.toNamed('/home', arguments: {'taskId': taskId});
        }
      case 'task_overdue':
        Get.toNamed('/home', arguments: {'filter': 'overdue'});
      case 'force_logout':
        // Implementation for force logout
        break;
    }
  }
}
