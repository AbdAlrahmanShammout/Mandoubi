import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:delivery/domain/entities/delivery/delivery_result.dart';
import 'package:delivery/domain/entities/delivery/non_delivery_reason.dart';
import 'package:delivery/domain/entities/delivery/recorded_delivery.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_bloc.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_event.dart';
import 'package:delivery/presentation/features/delivery/bloc/delivery_state.dart';
import 'package:delivery/presentation/features/delivery/widgets/delivery_result_form.dart';
import 'package:delivery/presentation/features/delivery/widgets/recorded_delivery_view.dart';

/// One invoice result. Closing after a stored result removes it from the open list.
class DeliveryResultPage extends StatefulWidget {
  const DeliveryResultPage({required this.task, super.key});

  final DeliveryTask task;

  @override
  State<DeliveryResultPage> createState() => _DeliveryResultPageState();
}

class _DeliveryResultPageState extends State<DeliveryResultPage> {
  final TextEditingController _recipientController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _recipientController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<DeliveryBloc, DeliveryState>(
          builder: (BuildContext context, DeliveryState state) {
            final RecordedDelivery? recorded = state.recorded;
            if (recorded != null) {
              return RecordedDeliveryView(
                recorded: recorded,
                onDone: () => Navigator.of(context).pop(true),
              );
            }
            return DeliveryResultForm(
              task: widget.task,
              state: state,
              recipientController: _recipientController,
              noteController: _noteController,
              onResult: (DeliveryResult result) {
                context.read<DeliveryBloc>().add(DeliveryResultChosen(result));
              },
              onReason: (NonDeliveryReason reason) {
                context.read<DeliveryBloc>().add(DeliveryReasonChosen(reason));
              },
              onSubmit: () => _submit(context),
              onBack: () => Navigator.of(context).pop(false),
            );
          },
        ),
      ),
    );
  }

  void _submit(BuildContext context) {
    context.read<DeliveryBloc>().add(
      DeliverySubmitted(
        invoiceId: widget.task.invoiceId,
        recipientName: _recipientController.text,
        note: _noteController.text,
      ),
    );
  }
}
