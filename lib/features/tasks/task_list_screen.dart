import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import '../../core/services/notification_navigation_service.dart';
import '../auth/auth_controller.dart';
import 'task_bloc.dart';
import 'widgets/filter_bottom_sheet.dart';
import 'widgets/task_item.dart';
import 'upsert_task_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final _authController = Get.find<AuthController>();
  late final TaskBloc _taskBloc;

  @override
  void initState() {
    super.initState();
    _taskBloc = Get.find<TaskBloc>();
    _taskBloc.add(LoadTasks());
    // Drain any notification deep-link queued before auth completed
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => NotificationNavigationService.processPending(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _taskBloc,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.blue.shade800,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text('My Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(icon: const Icon(Icons.filter_list), onPressed: () => _showFilterSheet(context)),
            IconButton(icon: const Icon(Icons.logout), onPressed: _authController.logout),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                onChanged: (q) => _taskBloc.add(SearchTasks(q)),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search tasks...',
                  hintStyle: const TextStyle(color: Colors.white60),
                  prefixIcon: const Icon(Icons.search, color: Colors.white60),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.15),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ),
        body: BlocConsumer<TaskBloc, TaskState>(
          listener: (context, state) {
            if (state is TaskLoaded && state.lastDeleted != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text('Deleted "${state.lastDeleted!.title}"'),
                action: SnackBarAction(label: 'Undo', onPressed: () => _taskBloc.add(UndoDeleteTask())),
                duration: const Duration(seconds: 5),
              ));
            }
          },
          builder: (context, state) {
            if (state is TaskLoading) return const Center(child: CircularProgressIndicator());
            if (state is TaskError) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(state.message, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 12),
                  ElevatedButton(onPressed: () => _taskBloc.add(LoadTasks()), child: const Text('Retry')),
                ]),
              );
            }
            if (state is TaskLoaded) {
              if (state.filteredTasks.isEmpty) {
                return Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.task_alt, size: 72, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text('No tasks found', style: TextStyle(fontSize: 18, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text('Tap + to create one', style: TextStyle(color: Colors.grey.shade400)),
                  ]),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(top: 8, bottom: 88),
                itemCount: state.filteredTasks.length,
                itemBuilder: (_, i) {
                  final task = state.filteredTasks[i];
                  return TaskItem(
                    task: task,
                    onTap: () => Get.to(() => UpsertTaskScreen(task: task)),
                    onDelete: () => _taskBloc.add(DeleteTask(task.id)),
                  );
                },
              );
            }
            return const SizedBox.shrink();
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Get.to(() => const UpsertTaskScreen()),
          backgroundColor: Colors.blue.shade800,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('New Task'),
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => BlocProvider.value(value: _taskBloc, child: const FilterBottomSheet()),
    );
  }
}
