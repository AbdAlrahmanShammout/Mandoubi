import 'package:dartz/dartz.dart';
import 'package:delivery/domain/entities/notifications/notification_page.dart';
import 'package:delivery/domain/failure/failure.dart';

/// Driver inbox. Assignment notices point at an invoice.
abstract class NotificationRepository {
  Future<Either<Failure, NotificationPage>> list({
    required int limit,
    required int offset,
  });

  Future<Either<Failure, int>> countUnread();

  Future<Either<Failure, void>> markRead(int id);

  Future<Either<Failure, int>> markAllRead();
}
