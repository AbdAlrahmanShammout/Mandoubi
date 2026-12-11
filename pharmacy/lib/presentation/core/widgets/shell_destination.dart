import 'package:flutter/material.dart';

/// One persistent destination in the pharmacy shell.
class ShellDestination {
  const ShellDestination({
    required this.label,
    required this.icon,
    required this.description,
  });

  final String label;
  final IconData icon;
  final String description;

  /// Destinations from the pharmacy product spec. The prepared list is an invoice.
  static const List<ShellDestination> all = [
    ShellDestination(
      label: 'الرئيسية',
      icon: Icons.home_outlined,
      description: 'الفاتورة غير المرسلة وآخر الطلبات يظهران هنا.',
    ),
    ShellDestination(
      label: 'المنتجات',
      icon: Icons.medication_outlined,
      description: 'تصفح المنتجات وابحث بالاسم أو الباركود أو بالكاميرا.',
    ),
    ShellDestination(
      label: 'الفاتورة',
      icon: Icons.receipt_long_outlined,
      description: 'جهّز الفاتورة على الجهاز قبل الإرسال.',
    ),
    ShellDestination(
      label: 'الطلبات',
      icon: Icons.list_alt_outlined,
      description: 'الطلبات المرسلة للقراءة فقط.',
    ),
    ShellDestination(
      label: 'الحساب',
      icon: Icons.person_outline,
      description: 'ملف الصيدلية وكشف الحساب.',
    ),
  ];
}
