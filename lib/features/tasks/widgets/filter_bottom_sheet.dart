import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import '../models/task_filter.dart';
import '../task_bloc.dart';

class FilterBottomSheet extends StatelessWidget {
  const FilterBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TaskBloc, TaskState>(
      builder: (context, state) {
        if (state is! TaskLoaded) return const SizedBox.shrink();
        final f = state.activeFilter;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Text('Filter & Sort', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton(
                  onPressed: () => context.read<TaskBloc>().add(FilterTasks(const TaskFilter())),
                  child: const Text('Reset'),
                ),
              ]),
              const SizedBox(height: 12),
              _label('Status'),
              Wrap(
                spacing: 8,
                children: FilterStatus.values.map((s) => FilterChip(
                  label: Text(s.name.capitalizeFirst!),
                  selected: f.status == s,
                  onSelected: (_) => context.read<TaskBloc>().add(FilterTasks(f.copyWith(status: s))),
                )).toList(),
              ),
              const SizedBox(height: 12),
              _label('Priority'),
              Wrap(
                spacing: 8,
                children: FilterPriority.values.map((p) => FilterChip(
                  label: Text(p.name.capitalizeFirst!),
                  selected: f.priority == p,
                  onSelected: (_) => context.read<TaskBloc>().add(FilterTasks(f.copyWith(priority: p))),
                )).toList(),
              ),
              const SizedBox(height: 12),
              _label('Sort By'),
              const SizedBox(height: 6),
              DropdownButtonFormField<SortBy>(
                value: f.sortBy,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  isDense: true,
                ),
                onChanged: (s) {
                  if (s != null) context.read<TaskBloc>().add(FilterTasks(f.copyWith(sortBy: s)));
                },
                items: SortBy.values
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.name.capitalizeFirst!)))
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.grey)),
  );
}
