import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/tasks/delivery_task.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';
import 'package:delivery/presentation/features/delivery/delivery_result_route.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_bloc.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_event.dart';
import 'package:delivery/presentation/features/tasks/bloc/tasks_state.dart';
import 'package:delivery/presentation/features/tasks/pages/pharmacy_stop_page.dart';
import 'package:delivery/presentation/features/tasks/widgets/pharmacy_stop_tile.dart';

/// Tasks tab: pharmacies to visit, then the invoices on the open stop.
class TasksPage extends StatefulWidget {
  const TasksPage({this.openResult, super.key});

  final DeliveryResultOpener? openResult;

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _refreshTasks(context);
    });
  }

  Future<void> _openResult(BuildContext context, DeliveryTask task) async {
    final DeliveryResultOpener open = widget.openResult ?? openDeliveryResult;
    final bool? recorded = await open(context, task);
    if (recorded != true || !context.mounted) {
      return;
    }
    await _refreshTasks(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TasksBloc, TasksState>(
      builder: (BuildContext context, TasksState state) {
        return PopScope(
          canPop: state.surface == TasksSurface.list,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (!didPop) {
              context.read<TasksBloc>().add(const TasksStepBack());
            }
          },
          child: state.surface == TasksSurface.stop && state.stop != null
              ? PharmacyStopPage(
                  stop: state.stop!,
                  onBack: () =>
                      context.read<TasksBloc>().add(const TasksStepBack()),
                  onRecord: (DeliveryTask task) => _openResult(context, task),
                )
              : _StopList(state: state),
        );
      },
    );
  }
}

class _StopList extends StatelessWidget {
  const _StopList({required this.state});

  final TasksState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.inset,
              AppSpacing.page,
              0,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.inset),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(AppSpacing.controlRadius),
              ),
              child: Text(
                state.error!,
                key: const Key('tasks-error'),
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.danger,
                ),
              ),
            ),
          ),
        Expanded(child: _StopListBody(state: state)),
      ],
    );
  }
}

class _StopListBody extends StatelessWidget {
  const _StopListBody({required this.state});

  final TasksState state;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.tasks.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.stops.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _refreshTasks(context),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.page),
          children: const [_EmptyStops()],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _refreshTasks(context),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          _OpenRoute(
            stopCount: state.stops.length,
            invoiceCount: state.tasks.length,
          ),
          const SizedBox(height: 18),
          const Text('الصيدليات', style: AppTypeScale.sectionTitleStyle),
          const SizedBox(height: 8),
          for (var index = 0; index < state.stops.length; index++) ...[
            PharmacyStopTile(
              stop: state.stops[index],
              onOpen: () => context.read<TasksBloc>().add(
                StopOpened(state.stops[index].key),
              ),
            ),
            if (index < state.stops.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _OpenRoute extends StatelessWidget {
  const _OpenRoute({required this.stopCount, required this.invoiceCount});

  final int stopCount;
  final int invoiceCount;

  @override
  Widget build(BuildContext context) {
    final String unit = stopCount == 1 ? 'صيدلية' : 'صيدليات';
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: DeliverySurfaces.darkPanel(accentEdge: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'الزيارات المفتوحة',
            style: TextStyle(
              color: Color(0xFFB8CCC3),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              text: '$stopCount ',
              children: [
                TextSpan(
                  text: unit,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$invoiceCount فواتير بانتظار التسجيل.',
            style: const TextStyle(color: Color(0xFF9FB4AC), fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _EmptyStops extends StatelessWidget {
  const _EmptyStops();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.inset),
      decoration: DeliverySurfaces.card(),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'لا توجد مهام تسليم',
            key: Key('tasks-empty'),
            style: AppTypeScale.pageTitleStyle,
          ),
          SizedBox(height: 4),
          Text(
            'ستظهر الصيدليات هنا عندما يعيّن المسؤول فواتير.',
            style: AppTypeScale.captionStyle,
          ),
        ],
      ),
    );
  }
}

/// Reloads open assignments. Opening the tab uses this so a new task appears.
Future<void> _refreshTasks(BuildContext context) {
  final Completer<void> done = Completer<void>();
  context.read<TasksBloc>().add(TasksRefreshRequested(done));
  return done.future;
}
