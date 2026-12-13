import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_bloc.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_event.dart';
import 'package:delivery/presentation/features/auth/bloc/auth_state.dart';
import 'package:delivery/presentation/features/auth/widgets/sign_in_form.dart';
import 'package:delivery/presentation/features/auth/widgets/syrian_mobile_field.dart';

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
        );
      },
    );
  }
}
