import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_event.dart';
import 'package:pharmacy/core/di/injection.dart';
import 'package:pharmacy/domain/usecase/registration/load_areas_use_case.dart';
import 'package:pharmacy/domain/usecase/registration/load_governorates_use_case.dart';
import 'package:pharmacy/domain/usecase/registration/register_pharmacy_use_case.dart';
import 'package:pharmacy/presentation/features/auth/pages/register_page.dart';
import 'package:pharmacy/presentation/features/auth/widgets/sign_in_form.dart';
import 'package:pharmacy/presentation/features/auth/widgets/syrian_mobile_field.dart';
import 'package:pharmacy/presentation/features/auth/bloc/auth_state.dart';

/// Sign-in form wired to [AuthBloc].
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _passwordVisible = false;

  @override
  void dispose() {
    _mobileController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (BuildContext context, AuthState state) {
        final String? message = state is Unauthenticated ? state.message : null;
        final bool sessionEnded =
            state is Unauthenticated && state.sessionEnded;
        return SignInForm(
          mobileController: _mobileController,
          passwordController: _passwordController,
          passwordVisible: _passwordVisible,
          isSubmitting: state is AuthSubmitting,
          message: message == null || message.isEmpty ? null : message,
          sessionEnded: sessionEnded,
          onTogglePassword: () =>
              setState(() => _passwordVisible = !_passwordVisible),
          onSubmit: () {
            context.read<AuthBloc>().add(
              SignInSubmitted(
                mobileNumber: syrianMobileFromLocal(_mobileController.text),
                password: _passwordController.text,
              ),
            );
          },
          onCreateAccount: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext routeContext) {
                  return RegisterPage(
                    loadGovernorates: getIt<LoadGovernoratesUseCase>(),
                    loadAreas: getIt<LoadAreasUseCase>(),
                    registerPharmacy: getIt<RegisterPharmacyUseCase>(),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
