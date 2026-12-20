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
    final enabled = onPressed != null && !isLoading;

    final foregroundColor = switch (variant) {
      AppButtonVariant.primary => AppColors.onPrimary,
      AppButtonVariant.secondary => AppColors.onSurface,
      AppButtonVariant.danger => AppColors.onError,
    };

    final BoxDecoration decoration = switch (variant) {
      AppButtonVariant.primary => BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: enabled
              ? const [AppColors.primary, Color(0xFF7779F0)]
              : [
                  AppColors.primary.withValues(alpha: 0.55),
                  const Color(0xFF7779F0).withValues(alpha: 0.55),
                ],
        ),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        boxShadow: enabled
            ? const [
                BoxShadow(
                  color: AppColors.primaryShadow,
                  blurRadius: 16,
                  offset: Offset(0, 7),
                ),
              ]
            : null,
      ),
      AppButtonVariant.secondary => BoxDecoration(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.outlineVariant, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.softShadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      AppButtonVariant.danger => BoxDecoration(
        color: enabled
            ? AppColors.error
            : AppColors.error.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
    };

    final childContent = isLoading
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
              if (leading != null) ...[leading!, const SizedBox(width: 10)],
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
          );

    final button = SizedBox(
      width: fullWidth ? double.infinity : null,
      child: DecoratedBox(
        decoration: decoration,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Center(child: childContent),
            ),
          ),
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
      enabled: enabled,
      child: button,
    );
  }
}
