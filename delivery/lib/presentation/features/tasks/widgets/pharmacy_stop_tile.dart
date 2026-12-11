import 'package:flutter/material.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_spacing.dart';
import 'package:delivery/core/theme/app_type_scale.dart';
import 'package:delivery/domain/entities/tasks/pharmacy_stop.dart';
import 'package:delivery/presentation/core/widgets/delivery_surfaces.dart';

/// One pharmacy the driver still has to visit.
class PharmacyStopTile extends StatelessWidget {
  const PharmacyStopTile({required this.stop, required this.onOpen, super.key});

  final PharmacyStop stop;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
      child: InkWell(
        key: Key('stop-${stop.mobileNumber}'),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.inset),
          decoration: DeliverySurfaces.card(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    child: const Icon(
                      Icons.storefront_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      stop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypeScale.bodyStyle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                stop.address,
                style: AppTypeScale.captionStyle.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(stop.mobileNumber, style: AppTypeScale.captionStyle),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'عدد الفواتير ${stop.tasks.length}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypeScale.captionStyle.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'فتح الزيارة',
                    style: AppTypeScale.captionStyle.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
