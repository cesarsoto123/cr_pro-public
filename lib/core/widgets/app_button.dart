import 'package:flutter/material.dart';

import '../../app/design/app_colors.dart';
import '../../app/design/app_motion.dart';
import '../../app/design/app_spacing.dart';
import '../../app/design/app_typography.dart';

/// Primary action: sky → violet gradient with dark ink, 52 px tall.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return _AppButton(
      variant: _ButtonVariant.primary,
      label: label,
      onPressed: onPressed,
      loading: loading,
      icon: icon,
    );
  }
}

/// Secondary action: surface fill with a 1 px border.
class AppSecondaryButton extends StatelessWidget {
  const AppSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return _AppButton(
      variant: _ButtonVariant.secondary,
      label: label,
      onPressed: onPressed,
      loading: loading,
      icon: icon,
    );
  }
}

/// Quiet action: text and icon only, for "Ver todo", "Saltar" or "Editar".
class AppGhostButton extends StatelessWidget {
  const AppGhostButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return _AppButton(
      variant: _ButtonVariant.ghost,
      label: label,
      onPressed: onPressed,
      loading: loading,
      icon: icon,
    );
  }
}

enum _ButtonVariant { primary, secondary, ghost }

const double _buttonHeight = 52;
const double _ghostHeight = 48;
const double _buttonRadius = 14;
const double _buttonHorizontalPadding = 20;

class _AppButton extends StatefulWidget {
  const _AppButton({
    required this.variant,
    required this.label,
    required this.onPressed,
    required this.loading,
    required this.icon,
  });

  final _ButtonVariant variant;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  State<_AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<_AppButton> {
  bool _pressed = false;

  bool get _isEnabled => widget.onPressed != null && !widget.loading;

  bool get _isVisuallyDisabled => widget.onPressed == null && !widget.loading;

  @override
  Widget build(BuildContext context) {
    final primaryForeground = Theme.of(context).colorScheme.onPrimary;
    final foreground = switch (widget.variant) {
      _ButtonVariant.primary =>
        _isVisuallyDisabled ? AppColors.textSecondary : primaryForeground,
      _ButtonVariant.secondary =>
        _isVisuallyDisabled ? AppColors.textTertiary : AppColors.text,
      _ButtonVariant.ghost =>
        _isVisuallyDisabled ? AppColors.textTertiary : AppColors.textSecondary,
    };

    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: widget.variant == _ButtonVariant.ghost
            ? _ghostHeight
            : _buttonHeight,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.variant == _ButtonVariant.ghost
              ? AppSpacing.sm
              : _buttonHorizontalPadding,
          vertical: AppSpacing.sm,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: _buildContent(foreground),
        ),
      ),
    );

    final button = switch (widget.variant) {
      _ButtonVariant.primary => _buildPrimary(content),
      _ButtonVariant.secondary => _buildSecondary(content),
      _ButtonVariant.ghost => _buildGhost(content),
    };

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.label,
      onTap: _isEnabled ? widget.onPressed : null,
      child: ExcludeSemantics(child: button),
    );
  }

  Widget _buildContent(Color foreground) {
    final showSpinner = widget.loading;
    final showIcon = !showSpinner && widget.icon != null;
    final spinnerColor = widget.variant == _ButtonVariant.primary
        ? Theme.of(context).colorScheme.onPrimary
        : AppColors.sky;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (showSpinner)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: spinnerColor,
            ),
          )
        else if (showIcon)
          Icon(widget.icon, size: 20, color: foreground),
        if (showSpinner || showIcon) const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            widget.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.button.copyWith(color: foreground),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimary(Widget content) {
    return AnimatedScale(
      scale: _pressed && _isEnabled ? 0.98 : 1,
      duration: AppMotion.fast,
      curve: AppMotion.standard,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _isVisuallyDisabled ? AppColors.disabled : null,
          gradient: _isVisuallyDisabled
              ? null
              : const LinearGradient(colors: [AppColors.sky, AppColors.violet]),
          borderRadius: BorderRadius.circular(_buttonRadius),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(_buttonRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _isEnabled ? widget.onPressed : null,
            onHighlightChanged: _isEnabled
                ? (highlighted) => setState(() => _pressed = highlighted)
                : null,
            highlightColor: Colors.white.withValues(alpha: 0.10),
            splashColor: Colors.white.withValues(alpha: 0.08),
            child: content,
          ),
        ),
      ),
    );
  }

  Widget _buildSecondary(Widget content) {
    return Material(
      color: _pressed && _isEnabled ? AppColors.surfaceHigh : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_buttonRadius),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _isEnabled ? widget.onPressed : null,
        onHighlightChanged: _isEnabled
            ? (highlighted) => setState(() => _pressed = highlighted)
            : null,
        splashColor: Colors.white.withValues(alpha: 0.06),
        child: content,
      ),
    );
  }

  Widget _buildGhost(Widget content) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(_buttonRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _isEnabled ? widget.onPressed : null,
        onHighlightChanged: _isEnabled
            ? (highlighted) => setState(() => _pressed = highlighted)
            : null,
        splashColor: Colors.white.withValues(alpha: 0.06),
        child: content,
      ),
    );
  }
}
