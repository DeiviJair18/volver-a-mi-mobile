import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = AppColors.surfaceLowest,
    this.borderRadius = AppRadii.xl,
    this.showBorder = true,
    this.onTap,
    this.semanticsId,
    this.semanticsLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final double borderRadius;
  final bool showBorder;
  final VoidCallback? onTap;
  final String? semanticsId;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(borderRadius),
      border: showBorder ? Border.all(color: AppColors.outlineVariant) : null,
      boxShadow: const [
        BoxShadow(
          color: AppColors.softShadow,
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    );

    Widget content = Container(
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(borderRadius),
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      ),
    );

    if (semanticsId != null || semanticsLabel != null) {
      content = Semantics(
        identifier: semanticsId,
        label: semanticsLabel,
        button: onTap != null,
        child: content,
      );
    }

    return content;
  }
}
