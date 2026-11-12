import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_colors.dart';
import 'package:pharmacy/core/theme/app_spacing.dart';
import 'package:pharmacy/core/theme/app_type_scale.dart';
import 'package:pharmacy/presentation/core/widgets/shell_brand.dart';

/// Phone sign-in surface. Type stays on the pharmacy scale, not the admin scale.
class SignInForm extends StatelessWidget {
  const SignInForm({
    required this.mobileController,
    required this.passwordController,
    required this.passwordVisible,
    required this.isSubmitting,
    required this.sessionEnded,
    required this.onTogglePassword,
    required this.onSubmit,
    this.message,
    super.key,
  });

  final TextEditingController mobileController;
  final TextEditingController passwordController;
  final bool passwordVisible;
  final bool isSubmitting;
  final bool sessionEnded;
  final String? message;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: ShellBrand(onDark: true),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'مرحباً بعودتك',
                      style: AppTypeScale.labelStyle.copyWith(
                        color: const Color(0xFF65C99A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'طلبات صيدليتك،\nفي مكان واحد.',
                      key: const Key('sign-in-headline'),
                      style: AppTypeScale.signInHeadlineStyle.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'سجّل الدخول برقم الموبايل وكلمة المرور التي أنشأها المسؤول.',
                      style: AppTypeScale.bodyStyle.copyWith(
                        color: const Color(0xFFA4B6AE),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.sheetRadius),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sessionEnded && message != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      color: AppColors.warningSoft,
                      child: Text(
                        message!,
                        style: AppTypeScale.labelStyle.copyWith(
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const Text('رقم الموبايل', style: AppTypeScale.labelStyle),
                  const SizedBox(height: 6),
                  TextField(
                    controller: mobileController,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    style: AppTypeScale.fieldStyle,
                    decoration: const InputDecoration(hintText: '0999000000'),
                  ),
                  const SizedBox(height: 12),
                  const Text('كلمة المرور', style: AppTypeScale.labelStyle),
                  const SizedBox(height: 6),
                  TextField(
                    controller: passwordController,
                    obscureText: !passwordVisible,
                    style: AppTypeScale.fieldStyle,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      suffixIcon: IconButton(
                        onPressed: onTogglePassword,
                        icon: Icon(
                          passwordVisible
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: AppSpacing.icon,
                        ),
                      ),
                    ),
                  ),
                  if (!sessionEnded && message != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      message!,
                      key: const Key('sign-in-error'),
                      style: AppTypeScale.labelStyle.copyWith(
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: isSubmitting ? null : onSubmit,
                    child: Text(isSubmitting ? 'جارٍ الدخول' : 'تسجيل الدخول'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'جلسة واحدة لكل صيدلية. تسجيل الدخول من جهاز جديد ينهي الجلسة السابقة.',
                    textAlign: TextAlign.center,
                    style: AppTypeScale.captionStyle.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
