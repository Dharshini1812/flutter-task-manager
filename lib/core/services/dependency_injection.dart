import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/auth/auth_repository.dart';
import '../../features/tasks/models/task_model.dart';
import '../../features/tasks/task_bloc.dart';
import '../../features/tasks/task_repository.dart';
import '../network/api_client.dart';
import 'secure_storage_service.dart';

class DependencyInjection {
  static Future<void> init() async {
    final taskBox = await Hive.openBox<TaskModel>('tasks');

    Get.lazyPut(() => SecureStorageService(), fenix: true);
    Get.lazyPut(() => ApiClient(Get.find()), fenix: true);
    Get.lazyPut<AuthRepository>(() => AuthRepositoryImpl(), fenix: true);
    Get.lazyPut(() => AuthController(Get.find(), Get.find()), fenix: true);
    
    Get.lazyPut<TaskRepository>(() => TaskRepositoryImpl(Get.find(), taskBox), fenix: true);
    Get.lazyPut(() => TaskBloc(Get.find()), fenix: true);
  }
}
