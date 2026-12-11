import 'package:dartz/dartz.dart';
import 'package:delivery/domain/entities/holdings/cash_position.dart';
import 'package:delivery/domain/failure/failure.dart';

/// Cash the signed-in driver still has to hand to the platform.
abstract class HoldingRepository {
  Future<Either<Failure, CashPosition>> readPosition();
}
