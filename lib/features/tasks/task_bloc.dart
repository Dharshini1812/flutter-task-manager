import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:rxdart/rxdart.dart';
import 'models/task_model.dart';
import 'models/task_filter.dart';
import 'task_repository.dart';

// Events
abstract class TaskEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadTasks extends TaskEvent {}
class AddTask extends TaskEvent { final TaskModel task; AddTask(this.task); @override List<Object?> get props => [task]; }
class UpdateTask extends TaskEvent { final TaskModel task; UpdateTask(this.task); @override List<Object?> get props => [task]; }
class DeleteTask extends TaskEvent { final String taskId; DeleteTask(this.taskId); @override List<Object?> get props => [taskId]; }
class UndoDeleteTask extends TaskEvent {}
class FilterTasks extends TaskEvent { final TaskFilter filter; FilterTasks(this.filter); @override List<Object?> get props => [filter]; }
class SearchTasks extends TaskEvent { final String query; SearchTasks(this.query); @override List<Object?> get props => [query]; }
class _ConfirmDelete extends TaskEvent { final String taskId; _ConfirmDelete(this.taskId); @override List<Object?> get props => [taskId]; }

// States
abstract class TaskState extends Equatable {
  @override
  List<Object?> get props => [];
}

class TaskInitial extends TaskState {}
class TaskLoading extends TaskState {}
class TaskLoaded extends TaskState {
  final List<TaskModel> allTasks;
  final List<TaskModel> filteredTasks;
  final TaskFilter activeFilter;
  final TaskModel? lastDeleted;

  TaskLoaded({
    required this.allTasks,
    required this.filteredTasks,
    required this.activeFilter,
    this.lastDeleted,
  });

  TaskLoaded copyWith({
    List<TaskModel>? allTasks,
    List<TaskModel>? filteredTasks,
    TaskFilter? activeFilter,
    TaskModel? lastDeleted,
  }) {
    return TaskLoaded(
      allTasks: allTasks ?? this.allTasks,
      filteredTasks: filteredTasks ?? this.filteredTasks,
      activeFilter: activeFilter ?? this.activeFilter,
      lastDeleted: lastDeleted, // Can be null to clear
    );
  }

  @override
  List<Object?> get props => [allTasks, filteredTasks, activeFilter, lastDeleted];
}

class TaskError extends TaskState {
  final String message;
  TaskError(this.message);
  @override
  List<Object?> get props => [message];
}

// BLoC
class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final TaskRepository _repository;
  Timer? _deleteTimer;

  TaskBloc(this._repository) : super(TaskInitial()) {
    on<LoadTasks>(_onLoadTasks);
    on<AddTask>(_onAddTask);
    on<UpdateTask>(_onUpdateTask);
    on<DeleteTask>(_onDeleteTask);
    on<UndoDeleteTask>(_onUndoDeleteTask);
    on<FilterTasks>(_onFilterTasks);
    on<SearchTasks>(_onSearchTasks, transformer: (events, mapper) {
      return events.debounceTime(const Duration(milliseconds: 300)).switchMap(mapper);
    });
    on<_ConfirmDelete>(_onConfirmDelete);
  }

  Future<void> _onLoadTasks(LoadTasks event, Emitter<TaskState> emit) async {
    emit(TaskLoading());
    final result = await _repository.getTasks();
    result.fold(
      (failure) => emit(TaskError(failure.message)),
      (tasks) {
        const filter = TaskFilter();
        emit(TaskLoaded(
          allTasks: tasks,
          filteredTasks: _applyFilter(tasks, filter),
          activeFilter: filter,
        ));
      },
    );
  }

  Future<void> _onAddTask(AddTask event, Emitter<TaskState> emit) async {
    if (state is! TaskLoaded) return;
    final currentState = state as TaskLoaded;
    
    final result = await _repository.addTask(event.task);
    result.fold(
      (failure) => emit(TaskError(failure.message)),
      (newTask) {
        final newAllTasks = List<TaskModel>.from(currentState.allTasks)..add(newTask);
        emit(currentState.copyWith(
          allTasks: newAllTasks,
          filteredTasks: _applyFilter(newAllTasks, currentState.activeFilter),
        ));
      },
    );
  }

  Future<void> _onUpdateTask(UpdateTask event, Emitter<TaskState> emit) async {
    if (state is! TaskLoaded) return;
    final currentState = state as TaskLoaded;

    final result = await _repository.updateTask(event.task);
    result.fold(
      (failure) => emit(TaskError(failure.message)),
      (updatedTask) {
        final newAllTasks = currentState.allTasks.map((t) => t.id == updatedTask.id ? updatedTask : t).toList();
        emit(currentState.copyWith(
          allTasks: newAllTasks,
          filteredTasks: _applyFilter(newAllTasks, currentState.activeFilter),
        ));
      },
    );
  }

  void _onDeleteTask(DeleteTask event, Emitter<TaskState> emit) {
    if (state is! TaskLoaded) return;
    final currentState = state as TaskLoaded;

    // A second delete while a timer is running: immediately commit the first
    // deletion so the undo window for the previous task isn't silently lost.
    if (_deleteTimer != null && currentState.lastDeleted != null) {
      _deleteTimer!.cancel();
      _repository.deleteTask(currentState.lastDeleted!.id);
    } else {
      _deleteTimer?.cancel();
    }

    final taskToDelete = currentState.allTasks.firstWhere((t) => t.id == event.taskId);
    final newAllTasks = currentState.allTasks.where((t) => t.id != event.taskId).toList();

    _deleteTimer = Timer(const Duration(seconds: 5), () {
      add(_ConfirmDelete(event.taskId));
    });

    emit(currentState.copyWith(
      allTasks: newAllTasks,
      filteredTasks: _applyFilter(newAllTasks, currentState.activeFilter),
      lastDeleted: taskToDelete,
    ));
  }

  void _onUndoDeleteTask(UndoDeleteTask event, Emitter<TaskState> emit) {
    if (state is! TaskLoaded || (state as TaskLoaded).lastDeleted == null) return;
    final currentState = state as TaskLoaded;

    _deleteTimer?.cancel();
    final restoredTask = currentState.lastDeleted!;
    final newAllTasks = List<TaskModel>.from(currentState.allTasks)..add(restoredTask);

    emit(currentState.copyWith(
      allTasks: newAllTasks,
      filteredTasks: _applyFilter(newAllTasks, currentState.activeFilter),
      lastDeleted: null,
    ));
  }

  Future<void> _onConfirmDelete(_ConfirmDelete event, Emitter<TaskState> emit) async {
    await _repository.deleteTask(event.taskId);
    // Clear lastDeleted so a later state change doesn't re-trigger the undo snackbar
    if (state is TaskLoaded) {
      emit((state as TaskLoaded).copyWith(lastDeleted: null));
    }
  }

  void _onFilterTasks(FilterTasks event, Emitter<TaskState> emit) {
    if (state is! TaskLoaded) return;
    final currentState = state as TaskLoaded;

    emit(currentState.copyWith(
      activeFilter: event.filter,
      filteredTasks: _applyFilter(currentState.allTasks, event.filter),
    ));
  }

  void _onSearchTasks(SearchTasks event, Emitter<TaskState> emit) {
    if (state is! TaskLoaded) return;
    final currentState = state as TaskLoaded;

    final newFilter = currentState.activeFilter.copyWith(searchQuery: event.query);
    emit(currentState.copyWith(
      activeFilter: newFilter,
      filteredTasks: _applyFilter(currentState.allTasks, newFilter),
    ));
  }

  List<TaskModel> _applyFilter(List<TaskModel> tasks, TaskFilter filter) {
    var filtered = tasks.where((task) {
      final matchesSearch = task.title.toLowerCase().contains(filter.searchQuery.toLowerCase());
      final matchesStatus = filter.status == FilterStatus.all || _mapStatus(task.status) == filter.status;
      final matchesPriority = filter.priority == FilterPriority.all || _mapPriority(task.priority) == filter.priority;
      return matchesSearch && matchesStatus && matchesPriority;
    }).toList();

    // Sorting
    switch (filter.sortBy) {
      case SortBy.dueDate:
        filtered.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      case SortBy.priority:
        filtered.sort((a, b) => b.priority.index.compareTo(a.priority.index)); // High to Low
      case SortBy.creationDate:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return filtered;
  }

  FilterStatus _mapStatus(TaskStatus status) {
    switch (status) {
      case TaskStatus.pending: return FilterStatus.pending;
      case TaskStatus.inProgress: return FilterStatus.inProgress;
      case TaskStatus.done: return FilterStatus.done;
      case TaskStatus.overdue: return FilterStatus.overdue;
    }
  }

  FilterPriority _mapPriority(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low: return FilterPriority.low;
      case TaskPriority.medium: return FilterPriority.medium;
      case TaskPriority.high: return FilterPriority.high;
    }
  }
}
