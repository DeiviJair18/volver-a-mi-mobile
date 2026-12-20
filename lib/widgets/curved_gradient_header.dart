import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Curved indigo-to-lavender header with subtle translucent decorative bubbles
/// for a layered, calm wellness-app aesthetic.
class CurvedGradientHeader extends StatelessWidget {
  const CurvedGradientHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.pageMargin,
      AppSpacing.md,
      AppSpacing.pageMargin,
      AppSpacing.section,
    ),
    this.colors = const [AppColors.primary, AppColors.indigoMid],
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppRadii.header),
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.primaryShadow,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppRadii.header),
        ),
        child: Stack(
          children: [
            // Subtle decorative translucent bubbles
            Positioned(
              top: -32,
              right: -24,
              child: IgnorePointer(
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -26,
              left: -18,
              child: IgnorePointer(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 48,
              right: 76,
              child: IgnorePointer(
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accentLime.withValues(alpha: 0.22),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(padding: padding, child: child),
            ),
          ],
        ),
      ),
    );
  }
}
