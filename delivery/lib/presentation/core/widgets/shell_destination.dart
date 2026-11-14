import 'package:flutter/material.dart';

/// One persistent destination in the driver shell.
class ShellDestination {
  const ShellDestination({
    required this.label,
    required this.icon,
    required this.description,
  });

  final String label;
  final IconData icon;
  final String description;

  /// Tasks first. Account holds the signed-in driver. Delivery results come later.
  static const List<ShellDestination> all = [
    ShellDestination(
      label: 'المهام',
      icon: Icons.local_shipping_outlined,
      description: 'الصيدليات المطلوب زيارتها تظهر هنا.',
    ),
    ShellDestination(
      label: 'الحساب',
      icon: Icons.person_outline,
      description: 'حساب المندوب على هذا الجهاز.',
    ),
  ];
}
