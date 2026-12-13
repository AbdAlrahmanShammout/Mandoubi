import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:delivery/core/theme/app_colors.dart';
import 'package:delivery/core/theme/app_type_scale.dart';

/// Builds the stored mobile number from the eight digits after 09.
String syrianMobileFromLocal(String localDigits) {
  return '09$localDigits';
}

/// Mobile field with a fixed 09 prefix and eight digits after it.
class SyrianMobileField extends StatelessWidget {
  const SyrianMobileField({required this.controller, super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.left,
        style: AppTypeScale.fieldStyle,
        maxLength: 8,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          counterText: '',
          hintText: '12345678',
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text(
                '09',
                style: AppTypeScale.fieldStyle.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 42, minHeight: 0),
        ),
      ),
    );
  }
}
