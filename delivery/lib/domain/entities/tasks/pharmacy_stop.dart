import 'package:delivery/domain/entities/tasks/delivery_task.dart';

/// Invoices for one pharmacy visit. The visit order follows the server list.
class PharmacyStop {
  const PharmacyStop({
    required this.name,
    required this.mobileNumber,
    required this.address,
    required this.tasks,
  });

  final String name;
  final String mobileNumber;
  final String address;
  final List<DeliveryTask> tasks;

  String get key => '$name|$mobileNumber|$address';

  bool matches(DeliveryTask task) {
    return name == task.pharmacyName &&
        mobileNumber == task.pharmacyMobile &&
        address == task.pharmacyAddress;
  }

  PharmacyStop copyWith({List<DeliveryTask>? tasks}) {
    return PharmacyStop(
      name: name,
      mobileNumber: mobileNumber,
      address: address,
      tasks: tasks ?? this.tasks,
    );
  }
}

/// Groups a server list into stops without sorting it again.
List<PharmacyStop> groupAssignedTasks(List<DeliveryTask> tasks) {
  final List<PharmacyStop> stops = [];
  for (final DeliveryTask task in tasks) {
    final int index = stops.indexWhere(
      (PharmacyStop stop) => stop.matches(task),
    );
    if (index < 0) {
      stops.add(
        PharmacyStop(
          name: task.pharmacyName,
          mobileNumber: task.pharmacyMobile,
          address: task.pharmacyAddress,
          tasks: [task],
        ),
      );
      continue;
    }
    final PharmacyStop current = stops[index];
    stops[index] = current.copyWith(tasks: [...current.tasks, task]);
  }
  return stops;
}
