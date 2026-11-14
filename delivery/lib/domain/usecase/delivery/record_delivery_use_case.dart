import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/delivery_submission.dart';
import 'package:delivery/domain/entities/delivery/delivery_text_limits.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/delivery_repository.dart';

/// Checks one result, then sends it once. It does not retry the request.
@lazySingleton
class RecordDeliveryUseCase {
  RecordDeliveryUseCase(this._repository);

  final DeliveryRepository _repository;

  Future<Either<Failure, RecordedDelivery>> call(
    DeliverySubmission submission,
  ) {
    final Either<Failure, DeliverySubmission> checked = _checked(submission);
    return checked.fold(
      (Failure failure) => Future.value(Left(failure)),
      _repository.record,
    );
  }

  Either<Failure, DeliverySubmission> _checked(DeliverySubmission input) {
    final String trimmedNote = input.note?.trim() ?? '';
    if (trimmedNote.length > DeliveryTextLimits.noteMaxLength) {
      return const Left(ValidationFailure('الملاحظة طويلة'));
    }
    final String? note = trimmedNote.isEmpty ? null : trimmedNote;
    if (input.result == DeliveryResult.notDelivered) {
      return _missed(input.invoiceId, input.reason, note);
    }
    return _handedOver(
      input.invoiceId,
      input.result,
      input.recipientName,
      note,
    );
  }

  Either<Failure, DeliverySubmission> _missed(
    int invoiceId,
    NonDeliveryReason? reason,
    String? note,
  ) {
    if (reason == null) {
      return const Left(ValidationFailure('اختر سبب عدم التسليم'));
    }
    return Right(
      DeliverySubmission(
        invoiceId: invoiceId,
        result: DeliveryResult.notDelivered,
        reason: reason,
        note: note,
      ),
    );
  }

  Either<Failure, DeliverySubmission> _handedOver(
    int invoiceId,
    DeliveryResult result,
    String? recipientName,
    String? note,
  ) {
    final String recipient = recipientName?.trim() ?? '';
    if (recipient.isEmpty) {
      return const Left(ValidationFailure('اكتب اسم المستلم'));
    }
    if (recipient.length < DeliveryTextLimits.recipientNameMinLength) {
      return const Left(ValidationFailure('اسم المستلم قصير'));
    }
    if (recipient.length > DeliveryTextLimits.recipientNameMaxLength) {
      return const Left(ValidationFailure('اسم المستلم طويل'));
    }
    return Right(
      DeliverySubmission(
        invoiceId: invoiceId,
        result: result,
        recipientName: recipient,
        note: note,
      ),
    );
  }
}
