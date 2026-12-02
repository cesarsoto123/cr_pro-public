import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/result/result.dart';
import '../domain/auth_validators.dart';
import 'session_controller.dart';
import 'widgets/auth_style.dart';
import 'widgets/auth_widgets.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await ref
        .read(sessionProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
      if (result is Failure<bool>) {
        _error = result.error.message;
      }
    });
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await ref.read(sessionProvider.notifier).signInWithGoogle();

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
      if (result is Failure<bool>) {
        _error = result.error.message;
      }
    });

    if (result is Ok<bool>) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Continúa en el navegador para iniciar sesión.'),
        ),
      );
    }
  }

  void _goToRegister() {
    if (!_isLoading) {
      context.go('/register');
    }
  }

  void _goToForgotPassword() {
    if (!_isLoading) {
      context.go('/forgot-password');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionMessage = ref.watch(sessionProvider).message;
    final error = _error ?? sessionMessage;

    return AuthScaffold(
      footer: AuthFooterLink(
        key: const Key('login_register'),
        label: '¿No tienes cuenta? ',
        action: 'Regístrate',
        onTap: _goToRegister,
      ),
      children: <Widget>[
        Text('¡Bienvenido!', style: AuthStyle.title),
        const SizedBox(height: 8),
        Text('Nos alegra verte', style: AuthStyle.subtitle),
        const SizedBox(height: 36),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AuthTextField(
                fieldKey: const Key('login_email'),
                controller: _emailController,
                hintText: 'Correo electrónico',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                validator: AuthValidators.email,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                fieldKey: const Key('login_password'),
                controller: _passwordController,
                hintText: 'Contraseña',
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                validator: AuthValidators.password,
                onFieldSubmitted: (_) {
                  if (!_isLoading) {
                    _submit();
                  }
                },
              ),
            ],
          ),
        ),
        if (error != null) ...<Widget>[
          const SizedBox(height: 14),
          AuthMessage(error, isError: true),
        ],
        const SizedBox(height: 20),
        AuthPrimaryButton(
          buttonKey: const Key('login_submit'),
          label: 'Iniciar sesión',
          loading: _isLoading,
          onPressed: _submit,
        ),
        const SizedBox(height: 14),
        AuthTextLink(
          label: '¿Olvidaste tu contraseña?',
          onTap: _goToForgotPassword,
        ),
        const SizedBox(height: 30),
        const AuthDivider('O inicia sesión con'),
        const SizedBox(height: 28),
        Center(
          child: AuthGoogleButton(
            buttonKey: const Key('login_google'),
            onPressed: _isLoading ? null : _signInWithGoogle,
          ),
        ),
      ],
    );
  }
}
