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
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
                        child: ShellBrand(
                          onDark: true,
                          caption: 'تطبيق الصيدلية',
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'منصة الصيدلية الذكية',
                                style: AppTypeScale.labelStyle.copyWith(
                                  color: AppColors.mint,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'كل احتياجات صيدليتك\nأقرب مما تتخيل',
                                key: const Key('sign-in-headline'),
                                style: AppTypeScale.signInHeadlineStyle
                                    .copyWith(color: Colors.white),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'اطلب، راجع، وتابع التوصيل من مساحة عمل واحدة صُممت ليومك.',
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
                            if (sessionEnded) ...[
                              Container(
                                key: const Key('session-ended'),
                                padding: const EdgeInsets.all(AppSpacing.inset),
                                decoration: BoxDecoration(
                                  color: AppColors.warningSoft,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.controlRadius,
                                  ),
                                  border: Border.all(
                                    color: const Color(0xFFEAD0A8),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.lock_outline,
                                      color: AppColors.warning,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'انتهت الجلسة',
                                            style: AppTypeScale.labelStyle
                                                .copyWith(
                                                  color: AppColors.warning,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'سجّل الدخول من جديد للمتابعة.',
                                            style: AppTypeScale.bodyStyle
                                                .copyWith(
                                                  color: AppColors.warning,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            const Text(
                              'رقم الموبايل',
                              style: AppTypeScale.labelStyle,
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: mobileController,
                              keyboardType: TextInputType.phone,
                              textDirection: TextDirection.ltr,
                              style: AppTypeScale.fieldStyle,
                              decoration: const InputDecoration(
                                hintText: '0999000000',
                                prefixIcon: Icon(
                                  Icons.phone_outlined,
                                  size: 18,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'كلمة المرور',
                              style: AppTypeScale.labelStyle,
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: passwordController,
                              obscureText: !passwordVisible,
                              style: AppTypeScale.fieldStyle,
                              decoration: InputDecoration(
                                hintText: '••••••••',
                                prefixIcon: const Icon(
                                  Icons.lock_outline,
                                  size: 18,
                                ),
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
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    isSubmitting
                                        ? 'جارٍ الدخول'
                                        : 'تسجيل الدخول',
                                  ),
                                  if (!isSubmitting) ...[
                                    const SizedBox(width: 8),
                                    const Icon(Icons.arrow_forward, size: 18),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'تواصل معنا للحصول على حسابك الخاص',
                              textAlign: TextAlign.center,
                              style: AppTypeScale.captionStyle.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'تسجيل الدخول متاح على موبايل واحد، والدخول من موبايل آخر ينهي الجلسة السابقة.',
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
              ),
            );
          },
        ),
      ),
    );
  }
}
