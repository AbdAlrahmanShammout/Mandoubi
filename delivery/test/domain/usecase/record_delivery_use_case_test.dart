import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/delivery_submission.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/domain/failure/failure.dart';
import 'package:delivery/domain/repositories/delivery_repository.dart';
import 'package:delivery/domain/usecase/delivery/record_delivery_use_case.dart';
import 'package:delivery/data/dto/delivery/record_delivery_request_dto.dart';

void main() {
  test('a delivered invoice needs a recipient before the request', () async {
    final _RecordingDelivery repository = _RecordingDelivery();
    final result = await RecordDeliveryUseCase(repository).call(
      const DeliverySubmission(
        invoiceId: 10,
        result: DeliveryResult.deliveredPaid,
        recipientName: ' ',
      ),
    );
    expect(
      result.fold((Failure failure) => failure.message, (_) => ''),
      'اكتب اسم المستلم',
    );
    expect(repository.calls, 0);
  });

  test('a short recipient and a long note stay off the request', () async {
    final _RecordingDelivery repository = _RecordingDelivery();
    final RecordDeliveryUseCase useCase = RecordDeliveryUseCase(repository);
    final Either<Failure, RecordedDelivery> shortName = await useCase.call(
      const DeliverySubmission(
        invoiceId: 10,
        result: DeliveryResult.deliveredUnpaid,
        recipientName: 'ا',
      ),
    );
    final Either<Failure, RecordedDelivery> longNote = await useCase.call(
      DeliverySubmission(
        invoiceId: 10,
        result: DeliveryResult.deliveredPaid,
        recipientName: 'لينا',
        note: 'ن' * 501,
      ),
    );
    expect(
      shortName.fold((Failure failure) => failure.message, (_) => ''),
      'اسم المستلم قصير',
    );
    expect(
      longNote.fold((Failure failure) => failure.message, (_) => ''),
      'الملاحظة طويلة',
    );
    expect(repository.calls, 0);
  });

  test('a missed delivery needs a reason and drops the recipient', () async {
    final _RecordingDelivery repository = _RecordingDelivery();
    final RecordDeliveryUseCase useCase = RecordDeliveryUseCase(repository);
    final Either<Failure, RecordedDelivery> missing = await useCase.call(
      const DeliverySubmission(
        invoiceId: 10,
        result: DeliveryResult.notDelivered,
      ),
    );
    expect(
      missing.fold((Failure failure) => failure.message, (_) => ''),
      'اختر سبب عدم التسليم',
    );
    final Either<Failure, RecordedDelivery> stored = await useCase.call(
      const DeliverySubmission(
        invoiceId: 10,
        result: DeliveryResult.notDelivered,
        recipientName: 'لينا',
        reason: NonDeliveryReason.pharmacyClosed,
        note: '  ',
      ),
    );
    expect(stored.isRight(), isTrue);
    expect(repository.calls, 1);
    expect(repository.last?.recipientName, isNull);
    expect(repository.last?.reason, NonDeliveryReason.pharmacyClosed);
    expect(repository.last?.note, isNull);
  });

  test('one paid result is sent once with the trimmed recipient', () async {
    final _RecordingDelivery repository = _RecordingDelivery();
    final Either<Failure, RecordedDelivery> stored =
        await RecordDeliveryUseCase(repository).call(
          const DeliverySubmission(
            invoiceId: 10,
            result: DeliveryResult.deliveredPaid,
            recipientName: '  لينا حسن  ',
            reason: NonDeliveryReason.paymentUnavailable,
            note: '  نقداً  ',
          ),
        );
    expect(stored.isRight(), isTrue);
    expect(repository.calls, 1);
    expect(repository.last?.result, DeliveryResult.deliveredPaid);
    expect(repository.last?.recipientName, 'لينا حسن');
    expect(repository.last?.reason, isNull);
    expect(repository.last?.note, 'نقداً');
    expect(stored.getOrElse(() => _sample).driverId, 9);
  });

  test('the result body leaves out fields the result does not use', () {
    final Map<String, dynamic> json = const RecordDeliveryRequestDto(
      result: 'NOT_DELIVERED',
      nonDeliveryReason: 'PHARMACY_CLOSED',
    ).toJson();
    expect(json['nonDeliveryReason'], 'PHARMACY_CLOSED');
    expect(json.containsKey('recipientName'), isFalse);
    expect(json.containsKey('note'), isFalse);
  });
}

class _RecordingDelivery implements DeliveryRepository {
  int calls = 0;
  DeliverySubmission? last;

  @override
  Future<Either<Failure, RecordedDelivery>> record(
    DeliverySubmission submission,
  ) async {
    calls += 1;
    last = submission;
    return Right(_sample);
  }
}

final RecordedDelivery _sample = RecordedDelivery(
  id: 3,
  assignmentId: 8,
  invoiceId: 10,
  driverId: 9,
  result: DeliveryResult.deliveredPaid,
  occurredAt: DateTime.utc(2026, 11, 15, 8, 30),
  invoiceStatus: 'DELIVERED_PAID',
  recipientName: 'لينا حسن',
);
