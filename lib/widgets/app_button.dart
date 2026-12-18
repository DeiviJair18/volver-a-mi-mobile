import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

enum AppButtonVariant { primary, secondary, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticsId,
    this.semanticsLabel,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.leading,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? semanticsId;
  final String? semanticsLabel;
  final AppButtonVariant variant;
  final bool isLoading;
  final Widget? leading;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch (variant) {
      AppButtonVariant.primary => AppColors.primary,
      AppButtonVariant.secondary => AppColors.surfaceLowest,
      AppButtonVariant.danger => AppColors.error,
    };

    final foregroundColor = switch (variant) {
      AppButtonVariant.primary => AppColors.onPrimary,
      AppButtonVariant.secondary => AppColors.onSurface,
      AppButtonVariant.danger => AppColors.onError,
    };

    final borderSide = variant == AppButtonVariant.secondary
        ? const BorderSide(color: AppColors.outlineVariant)
        : BorderSide.none;

    final button = SizedBox(
      width: fullWidth ? double.infinity : null,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          disabledBackgroundColor: backgroundColor.withValues(alpha: 0.55),
          disabledForegroundColor: foregroundColor.withValues(alpha: 0.8),
          elevation: variant == AppButtonVariant.secondary ? 0 : 2,
          shadowColor: AppColors.softShadow,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            side: borderSide,
          ),
        ),
        child: isLoading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: foregroundColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );

    if (semanticsId == null && semanticsLabel == null) {
      return button;
    }

    return Semantics(
      identifier: semanticsId,
      label: semanticsLabel ?? label,
      button: true,
      enabled: onPressed != null && !isLoading,
      child: button,
    );
  }
}
