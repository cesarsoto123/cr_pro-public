import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'widgets/auth_style.dart';
import 'widgets/auth_widgets.dart';

/// Pantalla de recuperación de contraseña.
///
/// Es una pantalla de demostración: todavía no envía correos reales. El botón
/// "Enviar" navega a la pantalla de nueva contraseña para poder revisar el
/// flujo completo del diseño.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _send() {
    context.go('/reset-password');
  }

  void _goToLogin() {
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      topSpacingFactor: 0.285,
      footer: AuthFooterLink(
        label: '¿Quieres intentar iniciar sesión? ',
        action: 'Inicia sesión',
        onTap: _goToLogin,
      ),
      children: <Widget>[
        Text('Recuperar contraseña', style: AuthStyle.screenTitle),
        const SizedBox(height: 8),
        Text(
          'Te enviaremos un enlace de recuperación a tu correo.',
          style: AuthStyle.smallSubtitle,
        ),
        const SizedBox(height: 20),
        AuthTextField(
          fieldKey: const Key('forgot_email'),
          controller: _emailController,
          hintText: 'Correo electrónico',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(
          buttonKey: const Key('forgot_submit'),
          label: 'Enviar',
          onPressed: _send,
        ),
      ],
    );
  }
}
