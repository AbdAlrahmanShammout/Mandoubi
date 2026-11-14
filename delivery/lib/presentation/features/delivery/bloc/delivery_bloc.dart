import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/delivery_submission.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/usecase/delivery/record_delivery_use_case.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_event.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_state.dart';

/// Records one invoice result. A second tap during the request is ignored.
@injectable
class DeliveryBloc extends Bloc<DeliveryEvent, DeliveryState> {
  DeliveryBloc(this._record) : super(const DeliveryState()) {
    on<DeliveryResultChosen>(_onResult);
    on<DeliveryReasonChosen>(_onReason);
    on<DeliverySubmitted>(_onSubmit);
  }

  final RecordDeliveryUseCase _record;

  void _onResult(DeliveryResultChosen event, Emitter<DeliveryState> emit) {
    if (state.isSubmitting || state.recorded != null) {
      return;
    }
    emit(
      state.copyWith(
        result: event.result,
        clearReason: event.result != DeliveryResult.notDelivered,
        clearError: true,
      ),
    );
  }

  void _onReason(DeliveryReasonChosen event, Emitter<DeliveryState> emit) {
    if (state.isSubmitting || state.recorded != null) {
      return;
    }
    emit(state.copyWith(reason: event.reason, clearError: true));
  }

  Future<void> _onSubmit(
    DeliverySubmitted event,
    Emitter<DeliveryState> emit,
  ) async {
    if (state.isSubmitting || state.recorded != null) {
      return;
    }
    final DeliveryResult? result = state.result;
    if (result == null) {
      emit(state.copyWith(error: 'اختر نتيجة التسليم'));
      return;
    }
    emit(state.copyWith(isSubmitting: true, clearError: true));
    final resultOutcome = await _record(
      DeliverySubmission(
        invoiceId: event.invoiceId,
        result: result,
        recipientName: event.recipientName,
        reason: state.reason,
        note: event.note,
      ),
    );
    resultOutcome.fold(
      (Failure failure) =>
          emit(state.copyWith(isSubmitting: false, error: failure.message)),
      (RecordedDelivery recorded) => emit(
        state.copyWith(
          isSubmitting: false,
          recorded: recorded,
          clearError: true,
        ),
      ),
    );
  }
}
