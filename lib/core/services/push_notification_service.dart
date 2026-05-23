import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import 'package:task_manager_app/features/auth/auth_controller.dart';
import 'local_notification_service.dart';
import 'notification_navigation_service.dart';

class PushNotificationService {
  static late final FirebaseMessaging _fcm;

  static Future<void> init() async {
    _fcm = FirebaseMessaging.instance;

    await _fcm.requestPermission(alert: true, badge: true, sound: true);

    try {
      await _fcm.getToken();
    } catch (_) {}

    _fcm.onTokenRefresh.listen((_) {
      // In production: re-save refreshed token to server
    });

    // Foreground: sync_complete shows snackbar; others show local notification
    FirebaseMessaging.onMessage.listen((message) {
      final type = message.data['type'];
      if (type == 'sync_complete') {
        Get.snackbar('Tasks Synced', 'Background sync completed',
            snackPosition: SnackPosition.BOTTOM,
            duration: const Duration(seconds: 3));
      } else if (message.notification != null) {
        LocalNotificationService.showNotification(
          id: message.hashCode,
          title: message.notification!.title ?? '',
          body: message.notification!.body ?? '',
          payload: type,
        );
      }
    });

    // Background tap — app was suspended
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    // Terminated — queue navigation so AuthMiddleware runs first
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) _queueFromTerminated(initialMessage);
  }

  static void _handleTap(RemoteMessage message) {
    final type = message.data['type'];
    final taskId = message.data['taskId'] as String?;
    switch (type) {
      case 'task_reminder':
        if (taskId != null) Get.toNamed('/home', arguments: {'taskId': taskId});
      case 'task_overdue':
        Get.toNamed('/home', arguments: {'filter': 'overdue'});
      case 'sync_complete':
        Get.snackbar('Tasks Synced', 'Background sync completed',
            snackPosition: SnackPosition.BOTTOM);
      case 'force_logout':
        _forceLogout();
    }
  }

  // Queue terminated-state intents — processed by TaskListScreen after auth
  static void _queueFromTerminated(RemoteMessage message) {
    final type = message.data['type'];
    final taskId = message.data['taskId'] as String?;
    switch (type) {
      case 'task_reminder':
        if (taskId != null) {
          NotificationNavigationService.queue('/home',
              arguments: {'taskId': taskId});
        }
      case 'task_overdue':
        NotificationNavigationService.queue('/home',
            arguments: {'filter': 'overdue'});
      case 'force_logout':
        _forceLogout();
    }
  }

  static void _forceLogout() {
    try {
      Get.find<AuthController>().logout();
    } catch (_) {
      // AuthController not yet registered in terminated state — queue redirect
      NotificationNavigationService.queue('/login');
    }
  }
}
