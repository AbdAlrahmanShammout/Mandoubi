import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/domain/entities/tasks/product_category.dart';

/// Shared driver surfaces, matching the pharmacy phone direction.
abstract final class DeliverySurfaces {
  static Color accent(ProductCategory category) {
    return switch (category) {
      ProductCategory.nationalMedicine => AppColors.national,
      ProductCategory.foreignMedicine => AppColors.foreign,
      ProductCategory.accessory => AppColors.accessory,
    };
  }

  static Color soft(ProductCategory category) {
    return switch (category) {
      ProductCategory.nationalMedicine => AppColors.nationalSoft,
      ProductCategory.foreignMedicine => AppColors.foreignSoft,
      ProductCategory.accessory => AppColors.accessorySoft,
    };
  }

  static IconData icon(ProductCategory category) {
    return switch (category) {
      ProductCategory.nationalMedicine => Icons.medication_outlined,
      ProductCategory.foreignMedicine => Icons.public,
      ProductCategory.accessory => Icons.medical_services_outlined,
    };
  }

  static BoxDecoration card({Color? accent}) {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      border: Border.all(
        color: accent?.withValues(alpha: 0.16) ?? AppColors.border,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0E0C3427),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    );
  }

  static BoxDecoration darkPanel({bool accentEdge = false}) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF092D22), Color(0xFF124C39)],
      ),
      border: accentEdge
          ? const BorderDirectional(
              start: BorderSide(color: AppColors.mint, width: 4),
            )
          : null,
      boxShadow: const [
        BoxShadow(
          color: Color(0x24082D20),
          blurRadius: 24,
          offset: Offset(0, 10),
        ),
      ],
    );
  }

  static Color statusColor(String status) {
    return switch (status) {
      'APPROVED' || 'DELIVERED_PAID' || 'COMPLETED' => AppColors.success,
      'REJECTED' || 'NOT_DELIVERED' => AppColors.danger,
      'PARTIALLY_APPROVED' || 'DELIVERED_UNPAID' => AppColors.warning,
      'ASSIGNED' || 'PARTIALLY_DELIVERED' => const Color(0xFF6B5BD6),
      _ => const Color(0xFF3D6CB5),
    };
  }
}
