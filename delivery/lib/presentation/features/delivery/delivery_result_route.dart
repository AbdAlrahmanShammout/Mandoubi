import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:delivery/core/di/injection.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_bloc.dart';
import 'package:delivery/presentation/features/delivery/pages/delivery_result_page.dart';

/// Opens the result page. Tests pass their own opener.
typedef DeliveryResultOpener =
    Future<bool?> Function(BuildContext context, DeliveryTask task);

/// Opens the result page above the shell. True means the server stored it.
Future<bool?> openDeliveryResult(BuildContext context, DeliveryTask task) {
  return Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (BuildContext routeContext) {
        return BlocProvider<DeliveryBloc>(
          create: (_) => getIt<DeliveryBloc>(),
          child: DeliveryResultPage(task: task),
        );
      },
    ),
  );
}
