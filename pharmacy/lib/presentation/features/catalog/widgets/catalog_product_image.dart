import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';

/// Product image at a fixed phone size. A missing URL stays a quiet placeholder.
class CatalogProductImage extends StatelessWidget {
  const CatalogProductImage({
    required this.imageUrl,
    required this.size,
    super.key,
  });

  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final String? url = imageUrl;
    return Container(
      width: size,
      height: size + 6,
      color: AppColors.primarySoft,
      alignment: Alignment.center,
      child: url == null || url.isEmpty
          ? Icon(
              Icons.medication_outlined,
              size: size * 0.4,
              color: AppColors.primary,
            )
          : Image.network(
              url,
              width: size,
              height: size + 6,
              fit: BoxFit.cover,
              errorBuilder:
                  (BuildContext context, Object error, StackTrace? stackTrace) {
                    return Icon(
                      Icons.medication_outlined,
                      size: size * 0.4,
                      color: AppColors.primary,
                    );
                  },
            ),
    );
  }
}
