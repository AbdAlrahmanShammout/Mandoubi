import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/core/session/session_signals.dart';
import 'package:delivery/domain/entities/auth/driver_profile.dart';
import 'package:delivery/domain/usecase/auth/read_current_driver_use_case.dart';
import 'package:delivery/domain/usecase/auth/sign_in_use_case.dart';
import 'package:delivery/domain/usecase/auth/sign_out_use_case.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_event.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_state.dart';

/// Owns driver sign-in, restore, and leaving this device.
@lazySingleton
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(
    this._signInUseCase,
    this._signOutUseCase,
    this._readCurrentDriverUseCase,
    SessionSignals sessionSignals,
  ) : super(const AuthChecking()) {
    on<SessionChecked>(_onSessionChecked);
    on<SignInSubmitted>(_onSignInSubmitted);
    on<SignOutRequested>(_onSignOutRequested);
    on<SessionRevoked>(_onSessionRevoked);
    _revokedSubscription = sessionSignals.revoked.listen((_) {
      add(const SessionRevoked());
    });
  }

  final SignInUseCase _signInUseCase;
  final SignOutUseCase _signOutUseCase;
  final ReadCurrentDriverUseCase _readCurrentDriverUseCase;
  late final StreamSubscription<void> _revokedSubscription;

  Future<void> _onSessionChecked(
    SessionChecked event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthChecking());
    final result = await _readCurrentDriverUseCase();
    result.fold(
      (failure) => emit(
        Unauthenticated(
          message: failure.message,
          sessionEnded: failure.message.contains('سجّل الدخول من جديد'),
        ),
      ),
      (driver) => emit(Authenticated(driver)),
    );
  }

  Future<void> _onSignInSubmitted(
    SignInSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthSubmitting());
    final result = await _signInUseCase(
      mobileNumber: event.mobileNumber,
      password: event.password,
    );
    result.fold(
      (failure) => emit(Unauthenticated(message: failure.message)),
      (driver) => emit(Authenticated(driver)),
    );
  }

  Future<void> _onSignOutRequested(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    final AuthState current = state;
    final DriverProfile? currentDriver = current is Authenticated
        ? current.driver
        : null;
    emit(AuthSubmitting(driver: currentDriver));
    final result = await _signOutUseCase();
    result.fold((failure) {
      if (currentDriver == null) {
        emit(Unauthenticated(message: failure.message));
        return;
      }
      emit(Authenticated(currentDriver));
    }, (_) => emit(const Unauthenticated()));
  }

  void _onSessionRevoked(SessionRevoked event, Emitter<AuthState> emit) {
    emit(
      const Unauthenticated(
        message: 'انتهت الجلسة. سجّل الدخول من جديد',
        sessionEnded: true,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _revokedSubscription.cancel();
    return super.close();
  }
}
