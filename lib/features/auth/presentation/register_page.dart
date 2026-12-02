import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/result/result.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_validators.dart';
import 'session_controller.dart';
import 'widgets/auth_style.dart';
import 'widgets/auth_widgets.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isLoading = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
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
      _info = null;
    });

    final result = await ref
        .read(sessionProvider.notifier)
        .signUp(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        );

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
      switch (result) {
        case Ok<SignUpOutcome>(value: final outcome):
          if (outcome.requiresEmailConfirmation) {
            _info = 'Revisa tu correo para confirmar la cuenta.';
          }
        case Failure<SignUpOutcome>(error: final error):
          _error = error.message;
      }
    });
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _info = null;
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

  void _goToLogin() {
    if (!_isLoading) {
      context.go('/login');
    }
  }

  void _goToForgotPassword() {
    if (!_isLoading) {
      context.go('/forgot-password');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      footer: AuthFooterLink(
        key: const Key('register_login'),
        label: '¿Ya tienes cuenta? ',
        action: 'Inicia sesión',
        onTap: _goToLogin,
      ),
      children: <Widget>[
        Text('Crea tu cuenta', style: AuthStyle.screenTitle),
        const SizedBox(height: 32),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AuthTextField(
                fieldKey: const Key('register_name'),
                controller: _nameController,
                hintText: 'Nombre completo',
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.name],
                validator: AuthValidators.displayName,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                fieldKey: const Key('register_email'),
                controller: _emailController,
                hintText: 'Correo electrónico',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                validator: AuthValidators.email,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                fieldKey: const Key('register_password'),
                controller: _passwordController,
                hintText: 'Contraseña',
                obscureText: true,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.newPassword],
                validator: AuthValidators.password,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                fieldKey: const Key('register_confirm'),
                controller: _confirmController,
                hintText: 'Confirma tu contraseña',
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.newPassword],
                validator: (value) => AuthValidators.confirmPassword(
                  value,
                  _passwordController.text,
                ),
                onFieldSubmitted: (_) {
                  if (!_isLoading) {
                    _submit();
                  }
                },
              ),
            ],
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 14),
          AuthMessage(_error!, isError: true),
        ],
        if (_info != null) ...<Widget>[
          const SizedBox(height: 14),
          AuthMessage(_info!),
        ],
        const SizedBox(height: 20),
        AuthPrimaryButton(
          buttonKey: const Key('register_submit'),
          label: 'Registrarse',
          loading: _isLoading,
          onPressed: _submit,
        ),
        const SizedBox(height: 14),
        AuthTextLink(
          label: '¿Olvidaste tu contraseña?',
          onTap: _goToForgotPassword,
        ),
        const SizedBox(height: 30),
        const AuthDivider('O regístrate con'),
        const SizedBox(height: 28),
        Center(
          child: AuthGoogleButton(
            buttonKey: const Key('register_google'),
            onPressed: _isLoading ? null : _signInWithGoogle,
          ),
        ),
      ],
    );
  }
}
