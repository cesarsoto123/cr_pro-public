import 'package:flutter/material.dart';

import 'widgets/auth_style.dart';
import 'widgets/auth_widgets.dart';

/// Pantalla de nueva contraseña.
///
/// Es una pantalla de demostración: todavía no actualiza la contraseña en el
/// backend, solo muestra el diseño y un aviso al guardar.
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _save() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Esta función estará disponible próximamente.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      topSpacingFactor: 0.285,
      children: <Widget>[
        Text('Nueva contraseña', style: AuthStyle.screenTitle),
        const SizedBox(height: 20),
        AuthTextField(
          fieldKey: const Key('reset_password'),
          controller: _passwordController,
          hintText: 'Nueva contraseña',
          obscureText: true,
          textInputAction: TextInputAction.next,
          autofillHints: const <String>[AutofillHints.newPassword],
        ),
        const SizedBox(height: 12),
        AuthTextField(
          fieldKey: const Key('reset_confirm'),
          controller: _confirmController,
          hintText: 'Repite la contraseña',
          obscureText: true,
          textInputAction: TextInputAction.done,
          autofillHints: const <String>[AutofillHints.newPassword],
        ),
        const SizedBox(height: 20),
        AuthPrimaryButton(
          buttonKey: const Key('reset_submit'),
          label: 'Guardar e iniciar sesión',
          onPressed: _save,
        ),
      ],
    );
  }
}
