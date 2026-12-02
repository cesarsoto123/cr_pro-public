import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/result/result.dart';
import '../data/auth_providers.dart';
import '../domain/auth_validators.dart';
import 'password_recovery_controller.dart';
import 'session_controller.dart';
import 'widgets/auth_style.dart';
import 'widgets/auth_widgets.dart';

/// Pantalla para definir la nueva contraseña tras abrir el enlace de
/// recuperación.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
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
        .updatePassword(_passwordController.text);

    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok<bool>(value: true):
        ref.read(passwordRecoveryProvider.notifier).complete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Contraseña actualizada.')),
        );
        context.go('/home');
      case Ok<bool>():
        setState(() {
          _isLoading = false;
          _error = 'No se pudo actualizar la contraseña. Inténtalo de nuevo.';
        });
      case Failure<bool>(error: final error):
        setState(() {
          _isLoading = false;
          _error = error.message;
        });
    }
  }

  Future<void> _cancel() async {
    if (_isLoading) {
      return;
    }

    ref.read(passwordRecoveryProvider.notifier).complete();
    await ref.read(sessionProvider.notifier).signOut();
    if (mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      topSpacingFactor: 0.285,
      footer: AuthTextLink(
        label: 'Cancelar y volver a iniciar sesión',
        onTap: _cancel,
      ),
      children: <Widget>[
        Text('Nueva contraseña', style: AuthStyle.screenTitle),
        const SizedBox(height: 8),
        Text(
          'Elige una contraseña de al menos 8 caracteres con letras y números.',
          style: AuthStyle.smallSubtitle,
        ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AuthTextField(
                fieldKey: const Key('reset_password'),
                controller: _passwordController,
                hintText: 'Nueva contraseña',
                obscureText: true,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.newPassword],
                validator: AuthValidators.password,
                enabled: !_isLoading,
              ),
              const SizedBox(height: 12),
              AuthTextField(
                fieldKey: const Key('reset_confirm'),
                controller: _confirmController,
                hintText: 'Repite la contraseña',
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.newPassword],
                validator: (value) => AuthValidators.confirmPassword(
                  value,
                  _passwordController.text,
                ),
                enabled: !_isLoading,
                onFieldSubmitted: (_) => _save(),
              ),
            ],
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 14),
          AuthMessage(_error!, isError: true),
        ],
        const SizedBox(height: 20),
        AuthPrimaryButton(
          buttonKey: const Key('reset_submit'),
          label: 'Guardar contraseña',
          loading: _isLoading,
          onPressed: _save,
        ),
      ],
    );
  }
}
