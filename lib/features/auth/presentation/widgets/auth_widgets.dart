import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../app/widgets/app_wordmark.dart';
import '../../../../core/widgets/app_logo.dart';
import 'auth_background.dart';
import 'auth_style.dart';

/// Dark aurora layout shared by login, register, recovery and reset.
///
/// Compact keeps one column with a pinned footer. Wide layouts split into a
/// brand panel and a form card.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.children,
    this.footer,
    this.topSpacingFactor = 0.20,
  });

  final List<Widget> children;
  final Widget? footer;
  final double topSpacingFactor;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isSplit = size.width >= AuthStyle.splitBreakpoint;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: AuthBackground(
          child: SafeArea(
            child: isSplit
                ? _SplitLayout(footer: footer, children: children)
                : _CompactLayout(
                    footer: footer,
                    topSpacing: math
                        .min(size.height * topSpacingFactor, 56)
                        .toDouble(),
                    children: children,
                  ),
          ),
        ),
      ),
    );
  }
}

class _CompactLayout extends StatelessWidget {
  const _CompactLayout({
    required this.children,
    required this.footer,
    required this.topSpacing,
  });

  final List<Widget> children;
  final Widget? footer;
  final double topSpacing;

  @override
  Widget build(BuildContext context) {
    final footerWidget = footer;

    return Column(
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AuthStyle.horizontalPadding,
            ),
            child: Center(
              child: ConstrainedBox(
                key: const Key('auth_compact'),
                constraints: const BoxConstraints(
                  maxWidth: AuthStyle.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(height: topSpacing),
                    ...children,
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (footerWidget != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AuthStyle.horizontalPadding,
              AppSpacing.xs,
              AuthStyle.horizontalPadding,
              AppSpacing.lg,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AuthStyle.maxContentWidth,
                ),
                child: footerWidget,
              ),
            ),
          ),
      ],
    );
  }
}

class _SplitLayout extends StatelessWidget {
  const _SplitLayout({required this.children, required this.footer});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final footerWidget = footer;

    return Row(
      children: <Widget>[
        const Expanded(child: _AuthBrandPanel()),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.lg,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AuthStyle.maxSplitCardWidth,
                ),
                child: Container(
                  key: const Key('auth_form_card'),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.bgElevated.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(AppRadii.sheet),
                    border: Border.all(color: AppColors.borderStrong),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ...children,
                      if (footerWidget != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.lg),
                        footerWidget,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthBrandPanel extends StatelessWidget {
  const _AuthBrandPanel();

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const Key('auth_brand_panel'),
      padding: const EdgeInsets.all(48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const AppWordmark(fontSize: 40),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Asciende cada semana.',
                style: AppTypography.display.copyWith(
                  fontSize: 46,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Tus pesos, tus reps y tus récords en un solo lugar.',
                style: AppTypography.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: <Widget>[
                  const AppLogo(height: 44, borderRadius: 10),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'CR SUPPS',
                    style: AppTypography.label.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dark translucent text field with a persistent label.
class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.validator,
    this.onFieldSubmitted,
    this.enabled = true,
  });

  final Key? fieldKey;
  final TextEditingController controller;
  final String hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final bool enabled;

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late bool _obscured = widget.obscureText;

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AuthStyle.fieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: widget.fieldKey,
      controller: widget.controller,
      obscureText: _obscured,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onFieldSubmitted: widget.onFieldSubmitted,
      enabled: widget.enabled,
      style: AuthStyle.fieldText,
      cursorColor: AppColors.sky,
      decoration: InputDecoration(
        labelText: widget.hintText,
        labelStyle: AuthStyle.hintText,
        floatingLabelStyle: AuthStyle.floatingLabel,
        filled: true,
        fillColor: AuthStyle.fieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        errorStyle: AuthStyle.fieldError,
        suffixIconConstraints: const BoxConstraints(
          minWidth: 44,
          minHeight: 44,
        ),
        suffixIcon: widget.obscureText
            ? IconButton(
                onPressed: () => setState(() => _obscured = !_obscured),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                iconSize: 20,
                color: AuthStyle.eyeInk,
                tooltip: _obscured
                    ? 'Mostrar contraseña'
                    : 'Ocultar contraseña',
                icon: Icon(
                  _obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              )
            : null,
        border: _border(AuthStyle.fieldBorder),
        enabledBorder: _border(AuthStyle.fieldBorder),
        focusedBorder: _border(AppColors.sky, width: 1.5),
        errorBorder: _border(AuthStyle.errorInk),
        focusedErrorBorder: _border(AuthStyle.errorInk, width: 1.5),
      ),
    );
  }
}

/// Gradient primary action for auth.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.buttonKey,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final interactive = !loading && onPressed != null;
    final visuallyDisabled = onPressed == null && !loading;
    final foreground = visuallyDisabled
        ? AppColors.textTertiary
        : AuthStyle.buttonInk;

    return Semantics(
      button: true,
      enabled: interactive,
      label: label,
      child: ExcludeSemantics(
        child: SizedBox(
          height: AuthStyle.buttonHeight,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: visuallyDisabled ? AppColors.disabled : null,
              gradient: visuallyDisabled ? null : AuthStyle.gradient,
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.control),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: buttonKey,
                onTap: interactive ? onPressed : null,
                highlightColor: Colors.white.withValues(alpha: 0.10),
                splashColor: Colors.white.withValues(alpha: 0.08),
                child: Center(
                  child: loading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: foreground,
                          ),
                        )
                      : Text(
                          label,
                          style: AuthStyle.buttonText.copyWith(
                            color: foreground,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Google sign-in action on a dark surface.
class AuthGoogleButton extends StatelessWidget {
  const AuthGoogleButton({
    super.key,
    required this.onPressed,
    this.buttonKey,
    this.label = 'Continuar con Google',
  });

  final VoidCallback? onPressed;
  final Key? buttonKey;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: ExcludeSemantics(
        child: SizedBox(
          height: AuthStyle.buttonHeight,
          width: double.infinity,
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
              side: const BorderSide(color: AppColors.borderStrong),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: buttonKey,
              onTap: onPressed,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Image.asset(
                    'assets/images/auth/google_g.png',
                    width: 20,
                    height: 20,
                    semanticLabel: 'Google',
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AuthStyle.buttonText.copyWith(
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AuthDivider extends StatelessWidget {
  const AuthDivider(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final textStyle = AuthStyle.dividerText;

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: textStyle),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final lineSpace =
            constraints.maxWidth - painter.width - AppSpacing.md * 2;

        if (lineSpace < 24) {
          return Text(label, textAlign: TextAlign.center, style: textStyle);
        }

        return Row(
          children: <Widget>[
            const Expanded(child: Divider(height: 1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(label, maxLines: 1, style: textStyle),
            ),
            const Expanded(child: Divider(height: 1)),
          ],
        );
      },
    );
  }
}

class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.label,
    required this.action,
    required this.onTap,
  });

  final String label;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Text.rich(
            TextSpan(
              style: AuthStyle.footerText,
              children: <InlineSpan>[
                TextSpan(text: label),
                TextSpan(text: action, style: AuthStyle.footerAction),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class AuthTextLink extends StatelessWidget {
  const AuthTextLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AuthStyle.linkText,
          ),
        ),
      ),
    );
  }
}

/// Inline error/info message with a dark readable surface.
class AuthMessage extends StatelessWidget {
  const AuthMessage(this.message, {super.key, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final accent = isError ? AppColors.error : AppColors.sky;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Text(
        message,
        style: AppTypography.secondary.copyWith(color: accent),
      ),
    );
  }
}
