import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/entities/notifications/app_notification.dart';
import 'package:pharmacy/domain/failure/failure.dart';
import 'package:pharmacy/domain/repositories/notification_repository.dart';
import 'package:pharmacy/presentation/features/notifications/bloc/notifications_event.dart';
import 'package:pharmacy/presentation/features/notifications/bloc/notifications_state.dart';

/// Reads the pharmacy inbox. Opening a row is decided by the page.
@injectable
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc(this._repository) : super(const NotificationsState()) {
    on<NotificationsStarted>(_onStart);
    on<NotificationsRefreshRequested>(_onRefresh);
    on<NotificationsNextPageRequested>(_onNext);
    on<NotificationReadRequested>(_onRead);
    on<NotificationsMarkAllRequested>(_onMarkAll);
  }

  final NotificationRepository _repository;
  static const int pageSize = 20;

  Future<void> _onStart(
    NotificationsStarted event,
    Emitter<NotificationsState> emit,
  ) {
    return _reload(emit);
  }

  Future<void> _onRefresh(
    NotificationsRefreshRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    try {
      await _reload(emit);
    } finally {
      if (!event.done.isCompleted) {
        event.done.complete();
      }
    }
  }

  Future<void> _reload(Emitter<NotificationsState> emit) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    final page = await _repository.list(limit: pageSize, offset: 0);
    final unread = await _repository.countUnread();
    final Failure? failure = page.fold(
      (Failure error) => error,
      (_) => unread.fold((Failure error) => error, (_) => null),
    );
    emit(
      state.copyWith(
        isLoading: false,
        items: page.fold(
          (_) => state.items,
          (loaded) => loaded.items,
        ),
        total: page.fold((_) => state.total, (loaded) => loaded.total),
        unreadCount: unread.fold((_) => state.unreadCount, (count) => count),
        error: failure?.message,
        clearError: failure == null,
      ),
    );
  }

  Future<void> _onNext(
    NotificationsNextPageRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (!state.hasMore || state.isLoading) {
      return;
    }
    emit(state.copyWith(isLoading: true, clearError: true));
    final page = await _repository.list(
      limit: pageSize,
      offset: state.items.length,
    );
    page.fold(
      (Failure failure) => emit(
        state.copyWith(isLoading: false, error: failure.message),
      ),
      (loaded) => emit(
        state.copyWith(
          isLoading: false,
          items: [...state.items, ...loaded.items],
          total: loaded.total,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onRead(
    NotificationReadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final result = await _repository.markRead(event.id);
    result.fold(
      (Failure failure) => emit(state.copyWith(error: failure.message)),
      (_) => emit(
        state.copyWith(
          items: [
            for (final AppNotification item in state.items)
              if (item.id == event.id)
                AppNotification(
                  id: item.id,
                  kind: item.kind,
                  title: item.title,
                  body: item.body,
                  resourceType: item.resourceType,
                  resourceId: item.resourceId,
                  readAt: DateTime.now(),
                  createdAt: item.createdAt,
                )
              else
                item,
          ],
          unreadCount: state.unreadCount > 0 ? state.unreadCount - 1 : 0,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onMarkAll(
    NotificationsMarkAllRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final result = await _repository.markAllRead();
    result.fold(
      (Failure failure) => emit(state.copyWith(error: failure.message)),
      (_) {
        add(const NotificationsStarted());
      },
    );
  }
}
