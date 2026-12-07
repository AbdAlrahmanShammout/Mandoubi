import 'dart:async';

/// Loads assigned stops and opens one pharmacy.
sealed class TasksEvent {
  const TasksEvent();
}

/// Loads the open assignment list.
final class TasksStarted extends TasksEvent {
  const TasksStarted();
}

/// Reloads the list. [done] completes when the request finishes.
final class TasksRefreshRequested extends TasksEvent {
  const TasksRefreshRequested(this.done);

  final Completer<void> done;
}

/// Opens the invoices for one pharmacy stop.
final class StopOpened extends TasksEvent {
  const StopOpened(this.key);

  final String key;
}

/// Returns from a stop to the list.
final class TasksStepBack extends TasksEvent {
  const TasksStepBack();
}

/// Opens the stop that contains one assigned invoice.
final class TaskInvoiceOpened extends TasksEvent {
  const TaskInvoiceOpened(this.invoiceId);

  final int invoiceId;
}
