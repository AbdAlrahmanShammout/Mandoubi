import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/pharmacy_stop.dart';

/// Where the tasks tab is: the stop list, or one pharmacy.
enum TasksSurface { list, stop }

/// Open assignments grouped into pharmacy stops.
class TasksState {
  const TasksState({
    this.tasks = const [],
    this.surface = TasksSurface.list,
    this.stopKey,
    this.isLoading = false,
    this.error,
  });

  final List<DeliveryTask> tasks;
  final TasksSurface surface;
  final String? stopKey;
  final bool isLoading;
  final String? error;

  List<PharmacyStop> get stops => groupAssignedTasks(tasks);

  PharmacyStop? get stop {
    final String? key = stopKey;
    if (key == null) {
      return null;
    }
    for (final PharmacyStop item in stops) {
      if (item.key == key) {
        return item;
      }
    }
    return null;
  }

  TasksState copyWith({
    List<DeliveryTask>? tasks,
    TasksSurface? surface,
    String? stopKey,
    bool? isLoading,
    String? error,
    bool clearStop = false,
    bool clearError = false,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      surface: surface ?? this.surface,
      stopKey: clearStop ? null : stopKey ?? this.stopKey,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}
