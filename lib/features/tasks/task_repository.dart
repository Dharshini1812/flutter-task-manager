import 'package:dartz/dartz.dart';
import 'package:hive/hive.dart';
import '../../core/network/api_client.dart';
import '../../core/network/failures.dart';
import 'models/task_model.dart';

abstract class TaskRepository {
  Future<Either<Failure, List<TaskModel>>> getTasks();
  Future<Either<Failure, TaskModel>> addTask(TaskModel task);
  Future<Either<Failure, TaskModel>> updateTask(TaskModel task);
  Future<Either<Failure, void>> deleteTask(String taskId);
  Future<List<TaskModel>> getCachedTasks();
}

class TaskRepositoryImpl implements TaskRepository {
  final ApiClient _apiClient;
  final Box<TaskModel> _taskBox;

  TaskRepositoryImpl(this._apiClient, this._taskBox);

  @override
  Future<Either<Failure, List<TaskModel>>> getTasks() async {
    final result = await _apiClient.request<List<dynamic>>(
      (dio) => dio.get('/todos?_limit=20'),
    );

    return result.fold(
      (failure) async {
        final cached = _taskBox.values.toList();
        if (cached.isNotEmpty) {
          return Right(cached);
        }
        return Left(failure);
      },
      (data) async {
        final tasks = data.map((json) => TaskModel.fromJson(json)).toList();
        // Sync with local cache
        await _taskBox.clear();
        for (var task in tasks) {
          await _taskBox.put(task.id, task);
        }
        return Right(tasks);
      },
    );
  }

  @override
  Future<Either<Failure, TaskModel>> addTask(TaskModel task) async {
    // In a real app, we would call the API. jsonplaceholder mock:
    final result = await _apiClient.request<Map<String, dynamic>>(
      (dio) => dio.post('/todos', data: {
        'title': task.title,
        'completed': task.status == TaskStatus.done,
        'userId': 1,
      }),
    );

    return result.fold(
      (failure) => Left(failure),
      (data) async {
        // Use the ID from API or original if it's a mock
        final newTask = task.copyWith(); // Simplified
        await _taskBox.put(newTask.id, newTask);
        return Right(newTask);
      },
    );
  }

  @override
  Future<Either<Failure, TaskModel>> updateTask(TaskModel task) async {
    final result = await _apiClient.request<Map<String, dynamic>>(
      (dio) => dio.put('/todos/${task.id}', data: {
        'title': task.title,
        'completed': task.status == TaskStatus.done,
      }),
    );

    return result.fold(
      (failure) => Left(failure),
      (data) async {
        await _taskBox.put(task.id, task);
        return Right(task);
      },
    );
  }

  @override
  Future<Either<Failure, void>> deleteTask(String taskId) async {
    final result = await _apiClient.request<Map<String, dynamic>>(
      (dio) => dio.delete('/todos/$taskId'),
    );

    return result.fold(
      (failure) => Left(failure),
      (data) async {
        await _taskBox.delete(taskId);
        return const Right(null);
      },
    );
  }

  @override
  Future<List<TaskModel>> getCachedTasks() async {
    return _taskBox.values.toList();
  }
}
