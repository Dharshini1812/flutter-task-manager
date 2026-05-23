import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'firebase_options.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/services/auth_middleware.dart';
import 'core/services/dependency_injection.dart';
import 'core/services/background_service.dart';
import 'core/services/local_notification_service.dart';
import 'core/services/push_notification_service.dart';
import 'features/auth/login_screen.dart';
import 'features/tasks/task_list_screen.dart';
import 'features/tasks/models/task_model.dart';

// Top-level function required by FCM — runs in a separate isolate when app is terminated/background.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
  if (message.data['type'] == 'force_logout') {
    const storage = FlutterSecureStorage();
    await storage.deleteAll();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    await PushNotificationService.init();
  } catch (e) {
  }

  await Hive.initFlutter();
  Hive.registerAdapter(TaskModelAdapter());
  Hive.registerAdapter(TaskPriorityAdapter());
  Hive.registerAdapter(TaskStatusAdapter());
  
  await LocalNotificationService.init();
  await BackgroundService.initializeService();
  
  // Initialize dependencies
  await DependencyInjection.init();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Task Manager App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
        fontFamily: 'Inter', // Assuming Inter is available or fallback to default
      ),
      initialRoute: '/home', // AuthMiddleware will handle redirection to /login if needed
      getPages: [
        GetPage(
          name: '/login',
          page: () => const LoginScreen(),
        ),
        GetPage(
          name: '/home',
          page: () => const TaskListScreen(),
          middlewares: [AuthMiddleware()],
        ),
      ],
    );
  }
}
