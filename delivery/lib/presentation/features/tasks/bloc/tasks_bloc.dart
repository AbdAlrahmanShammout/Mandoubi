import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/domain/entities/tasks/pharmacy_stop.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/usecase/tasks/list_assigned_tasks_use_case.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_state.dart';

/// Reads assigned stops. Recording a result lives in the delivery feature.
@injectable
class TasksBloc extends Bloc<TasksEvent, TasksState> {
  TasksBloc(this._listAssigned) : super(const TasksState()) {
    on<TasksStarted>(_onLoad);
    on<TasksRefreshRequested>(_onRefresh);
    on<StopOpened>(_onOpen);
    on<TasksStepBack>(_onBack);
    on<TaskInvoiceOpened>(_onInvoice);
  }

  final ListAssignedTasksUseCase _listAssigned;

  Future<void> _onLoad(TasksStarted event, Emitter<TasksState> emit) {
    return _load(emit);
  }

  Future<void> _onRefresh(
    TasksRefreshRequested event,
    Emitter<TasksState> emit,
  ) async {
    try {
      await _load(emit);
    } finally {
      if (!event.done.isCompleted) {
        event.done.complete();
      }
    }
  }

  Future<void> _load(Emitter<TasksState> emit) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final result = await _listAssigned();
    result.fold(
      (Failure failure) =>
          emit(state.copyWith(isLoading: false, error: failure.message)),
      (List<DeliveryTask> tasks) => emit(_loaded(tasks)),
    );
  }

  TasksState _loaded(List<DeliveryTask> tasks) {
    final bool stopRemains = _stopRemains(state.stopKey, tasks);
    return state.copyWith(
      isLoading: false,
      tasks: tasks,
      clearError: true,
      surface: stopRemains ? state.surface : TasksSurface.list,
      clearStop: state.stopKey != null && !stopRemains,
    );
  }

  bool _stopRemains(String? stopKey, List<DeliveryTask> tasks) {
    if (stopKey == null) {
      return true;
    }
    return groupAssignedTasks(
      tasks,
    ).any((PharmacyStop stop) => stop.key == stopKey);
  }

  void _onOpen(StopOpened event, Emitter<TasksState> emit) {
    final bool known = state.stops.any(
      (PharmacyStop stop) => stop.key == event.key,
    );
    if (!known) {
      return;
    }
    emit(
      state.copyWith(
        surface: TasksSurface.stop,
        stopKey: event.key,
        clearError: true,
      ),
    );
  }

  Future<void> _onInvoice(
    TaskInvoiceOpened event,
    Emitter<TasksState> emit,
  ) async {
    List<DeliveryTask> tasks = state.tasks;
    if (tasks.isEmpty) {
      emit(state.copyWith(isLoading: true, clearError: true));
      final result = await _listAssigned();
      final Failure? failure = result.fold(
        (Failure error) => error,
        (_) => null,
      );
      if (failure != null) {
        emit(state.copyWith(isLoading: false, error: failure.message));
        return;
      }
      tasks = result.fold((_) => const <DeliveryTask>[], (loaded) => loaded);
    }
    DeliveryTask? match;
    for (final DeliveryTask task in tasks) {
      if (task.invoiceId == event.invoiceId) {
        match = task;
      }
    }
    if (match == null) {
      emit(
        state.copyWith(
          isLoading: false,
          tasks: tasks,
          error: 'هذه الفاتورة ليست ضمن المهام الحالية',
        ),
      );
      return;
    }
    final PharmacyStop stop = groupAssignedTasks(
      tasks,
    ).firstWhere((PharmacyStop item) => item.matches(match!));
    emit(
      state.copyWith(
        isLoading: false,
        tasks: tasks,
        surface: TasksSurface.stop,
        stopKey: stop.key,
        clearError: true,
      ),
    );
  }

  void _onBack(TasksStepBack event, Emitter<TasksState> emit) {
    emit(
      state.copyWith(
        surface: TasksSurface.list,
        clearStop: true,
        clearError: true,
      ),
    );
  }
}
