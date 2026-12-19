import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Full-viewport soft lilac/cream gradient canvas with subtle ambient glows.
/// Wrap any [Scaffold] (with `backgroundColor: Colors.transparent`) or screen
/// body so the entire view has warm tonal depth instead of a flat solid color.
class AppGradientBackground extends StatelessWidget {
  const AppGradientBackground({
    super.key,
    required this.child,
    this.gradient = AppTheme.pageGradient,
    this.showAmbientGlows = true,
  });

  final Widget child;
  final Gradient gradient;
  final bool showAmbientGlows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(gradient: gradient),
      child: showAmbientGlows
          ? Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  child: Stack(
                    children: [
                      Positioned(
                        top: -70,
                        right: -60,
                        child: Container(
                          width: 240,
                          height: 240,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.tertiary.withValues(alpha: 0.22),
                                AppColors.tertiary.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 40,
                        left: -70,
                        child: Container(
                          width: 250,
                          height: 250,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.secondary.withValues(alpha: 0.14),
                                AppColors.secondary.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -80,
                        right: -40,
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AppColors.tertiary.withValues(alpha: 0.18),
                                AppColors.tertiary.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                child,
              ],
            )
          : child,
    );
  }
}
