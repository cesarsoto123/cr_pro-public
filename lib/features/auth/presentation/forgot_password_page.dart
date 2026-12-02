import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/result/result.dart';
import '../data/auth_providers.dart';
import '../domain/auth_validators.dart';
import 'widgets/auth_style.dart';
import 'widgets/auth_widgets.dart';

/// Pantalla para solicitar el enlace de recuperación de contraseña.
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isLoading = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isLoading) {
      return;
    }

    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await ref
        .read(authRepositoryProvider)
        .sendPasswordReset(_emailController.text.trim());

    if (!mounted) {
      return;
    }

    setState(() {
      _isLoading = false;
      switch (result) {
        case Ok<bool>():
          _sent = true;
        case Failure<bool>(error: final error):
          _error = error.message;
      }
    });
  }

  void _goToLogin() {
    if (!_isLoading) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final footer = AuthFooterLink(
      label: '¿Quieres intentar iniciar sesión? ',
      action: 'Inicia sesión',
      onTap: _goToLogin,
    );

    if (_sent) {
      return AuthScaffold(
        topSpacingFactor: 0.285,
        footer: footer,
        children: <Widget>[
          Text('Revisa tu correo', style: AuthStyle.screenTitle),
          const SizedBox(height: 12),
          Text(
            'Enviamos un enlace de recuperación a ${_emailController.text.trim()}. '
            'Ábrelo en este teléfono para definir tu nueva contraseña.',
            style: AuthStyle.smallSubtitle,
          ),
          const SizedBox(height: 20),
          const AuthMessage(
            'El enlace es de un solo uso y caduca. Si no lo ves, revisa la '
            'carpeta de spam.',
          ),
          const SizedBox(height: 20),
          AuthPrimaryButton(
            buttonKey: const Key('forgot_back_login'),
            label: 'Volver a iniciar sesión',
            onPressed: _goToLogin,
          ),
        ],
      );
    }

    return AuthScaffold(
      topSpacingFactor: 0.285,
      footer: footer,
      children: <Widget>[
        Text('Recuperar contraseña', style: AuthStyle.screenTitle),
        const SizedBox(height: 8),
        Text(
          'Te enviaremos un enlace de recuperación a tu correo.',
          style: AuthStyle.smallSubtitle,
        ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: AuthTextField(
            fieldKey: const Key('forgot_email'),
            controller: _emailController,
            hintText: 'Correo electrónico',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.email],
            validator: AuthValidators.email,
            enabled: !_isLoading,
            onFieldSubmitted: (_) => _send(),
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 14),
          AuthMessage(_error!, isError: true),
        ],
        const SizedBox(height: 20),
        AuthPrimaryButton(
          buttonKey: const Key('forgot_submit'),
          label: 'Enviar enlace',
          loading: _isLoading,
          onPressed: _send,
        ),
      ],
    );
  }
}
