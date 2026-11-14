import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/tasks/pharmacy_stop.dart';

/// One pharmacy the driver still has to visit.
class PharmacyStopTile extends StatelessWidget {
  const PharmacyStopTile({required this.stop, required this.onOpen, super.key});

  final PharmacyStop stop;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: InkWell(
        key: Key('stop-${stop.mobileNumber}'),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stop.name,
                style: AppTypeScale.bodyStyle.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                stop.address,
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(stop.mobileNumber, style: AppTypeScale.captionStyle),
              const SizedBox(height: 4),
              Text(
                'عدد الفواتير ${stop.tasks.length}',
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
