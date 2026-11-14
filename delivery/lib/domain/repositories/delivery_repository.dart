import 'package:dartz/dartz.dart';
import 'package:delivery/domain/entities/delivery/delivery_submission.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/domain/failure/failure.dart';

/// Records one delivery result. The server ignores a repeated identical submit.
abstract class DeliveryRepository {
  Future<Either<Failure, RecordedDelivery>> record(
    DeliverySubmission submission,
  );
}
