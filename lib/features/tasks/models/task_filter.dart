import 'task_model.dart';

enum FilterStatus { all, pending, inProgress, done, overdue }
enum FilterPriority { all, low, medium, high }
enum SortBy { dueDate, priority, creationDate }

class TaskFilter {
  final FilterStatus status;
  final FilterPriority priority;
  final SortBy sortBy;
  final String searchQuery;

  const TaskFilter({
    this.status = FilterStatus.all,
    this.priority = FilterPriority.all,
    this.sortBy = SortBy.dueDate,
    this.searchQuery = '',
  });

  TaskFilter copyWith({
    FilterStatus? status,
    FilterPriority? priority,
    SortBy? sortBy,
    String? searchQuery,
  }) {
    return TaskFilter(
      status: status ?? this.status,
      priority: priority ?? this.priority,
      sortBy: sortBy ?? this.sortBy,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}
