import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../features/tasks/models/task_model.dart';

class BackgroundService {
  static Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: 'my_foreground',
        initialNotificationTitle: 'Task Sync Service',
        initialNotificationContent: 'Running in background',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: true,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );

    service.startService();
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    DartPluginRegistrant.ensureInitialized();

    if (service is AndroidServiceInstance) {
      service.on('setAsForeground').listen((event) {
        service.setAsForegroundService();
      });

      service.on('setAsBackground').listen((event) {
        service.setAsBackgroundService();
      });
    }

    service.on('stopService').listen((event) {
      service.stopSelf();
    });

    // Initialize Hive for background isolate (separate from main isolate)
    await Hive.initFlutter();
    if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(TaskModelAdapter());
    if (!Hive.isAdapterRegistered(0))
      Hive.registerAdapter(TaskPriorityAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(TaskStatusAdapter());

    // Initialize local notifications independently in this isolate
    final notifications = FlutterLocalNotificationsPlugin();
    await notifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );

    Timer.periodic(const Duration(minutes: 15), (timer) async {
      await _performSync(service, notifications);
    });
  }

  static Future<void> _performSync(
    ServiceInstance service,
    FlutterLocalNotificationsPlugin notifications,
  ) async {
    final box = await Hive.openBox<TaskModel>('tasks');
    int overdueCount = 0;

    final tasks = box.values.toList();
    for (var i = 0; i < tasks.length; i++) {
      final task = tasks[i];
      if (task.status == TaskStatus.pending &&
          task.dueDate.isBefore(DateTime.now())) {
        final updatedTask = task.copyWith(status: TaskStatus.overdue);
        await box.put(task.id, updatedTask);
        overdueCount++;
      }
    }

    if (overdueCount > 0) {
      await notifications.show(
        1,
        'Overdue Tasks',
        'You have $overdueCount tasks that are now overdue!',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'task_channel',
            'Task Notifications',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    }

    service.invoke('syncComplete', {'overdueCount': overdueCount});
    await box.close();
  }
}
