import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import '../auth/auth_controller.dart';
import 'models/task_model.dart';
import 'models/task_filter.dart';
import 'task_bloc.dart';
import 'widgets/task_item.dart';
import 'upsert_task_screen.dart';

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final AuthController _authController = Get.find<AuthController>();
  late final TaskBloc _taskBloc;

  @override
  void initState() {
    super.initState();
    _taskBloc = Get.find<TaskBloc>();
    _taskBloc.add(LoadTasks());
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _taskBloc,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
          actions: [
            IconButton(
              onPressed: () => _showFilterSheet(context),
              icon: const Icon(Icons.filter_list),
            ),
            IconButton(
              onPressed: () => _authController.logout(),
              icon: const Icon(Icons.logout),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                onChanged: (query) => _taskBloc.add(SearchTasks(query)),
                decoration: InputDecoration(
                  hintText: 'Search tasks...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ),
        body: BlocConsumer<TaskBloc, TaskState>(
          listener: (context, state) {
            if (state is TaskLoaded && state.lastDeleted != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Task "${state.lastDeleted!.title}" deleted'),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () => _taskBloc.add(UndoDeleteTask()),
                  ),
                  duration: const Duration(seconds: 5),
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is TaskLoading) {
              return const Center(child: CircularProgressIndicator());
            } else if (state is TaskError) {
              return Center(child: Text(state.message, style: const TextStyle(color: Colors.red)));
            } else if (state is TaskLoaded) {
              if (state.filteredTasks.isEmpty) {
                return const Center(child: Text('No tasks found.'));
              }
              return ListView.builder(
                itemCount: state.filteredTasks.length,
                itemBuilder: (context, index) {
                  final task = state.filteredTasks[index];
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
        floatingActionButton: FloatingActionButton(
          onPressed: () => Get.to(() => const UpsertTaskScreen()),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return BlocProvider.value(
          value: _taskBloc,
          child: const _FilterBottomSheet(),
        );
      },
    );
  }
}

class _FilterBottomSheet extends StatelessWidget {
  const _FilterBottomSheet();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TaskBloc, TaskState>(
      builder: (context, state) {
        if (state is! TaskLoaded) return const SizedBox.shrink();
        final currentFilter = state.activeFilter;

        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Filter & Sort', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              const Text('Status', style: TextStyle(fontWeight: FontWeight.bold)),
              Wrap(
                spacing: 8,
                children: FilterStatus.values.map((status) {
                  return FilterChip(
                    label: Text(status.name.capitalizeFirst!),
                    selected: currentFilter.status == status,
                    onSelected: (val) {
                      context.read<TaskBloc>().add(FilterTasks(currentFilter.copyWith(status: status)));
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text('Sort By', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<SortBy>(
                value: currentFilter.sortBy,
                isExpanded: true,
                onChanged: (sortBy) {
                  if (sortBy != null) {
                    context.read<TaskBloc>().add(FilterTasks(currentFilter.copyWith(sortBy: sortBy)));
                  }
                },
                items: SortBy.values.map((sort) {
                  return DropdownMenuItem(value: sort, child: Text(sort.name.capitalizeFirst!));
                }).toList(),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
