import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/mascot_widget.dart';

class OnboardingTransitionScreen extends StatefulWidget {
  const OnboardingTransitionScreen({super.key});

  @override
  State<OnboardingTransitionScreen> createState() =>
      _OnboardingTransitionScreenState();
}

class _OnboardingTransitionScreenState
    extends State<OnboardingTransitionScreen> {
  Future<void> _handleContinue() async {
    final auth = context.read<AuthProvider>();

    if (auth.draftRawStory.trim().length >= 15) {
      final ok = await auth.submitOnboarding();
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                auth.errorMessage ??
                    'No pudimos guardar tu historia. Intenta nuevamente.',
              ),
              backgroundColor: AppColors.error,
            ),
          );
        return;
      }
    }

    if (!mounted) return;
    context.go('/onboarding/start-date');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.tertiary,
              AppColors.primaryContainer,
              Color(0xFFFBF6EE),
              Color(0xFFF1EAFF),
            ],
            stops: [0.0, 0.45, 0.78, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Subtle top cloud + lime sparkle
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomPaint(
                      size: const Size(92, 52),
                      painter: _SoftCloudPainter(opacity: 0.72),
                    ),
                    CustomPaint(
                      size: const Size(28, 28),
                      painter: _LimeSparklePainter(),
                    ),
                  ],
                ),

                // Centered serene hero
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const MascotWidget(variant: MascotVariant.transition),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLowest,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.softShadow,
                              blurRadius: 12,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.accentLime,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              auth.isLoading
                                  ? 'Preparando tu espacio seguro...'
                                  : 'Tu espacio está listo',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: Text(
                          'Hoy empieza tu nuevo capítulo',
                          textAlign: TextAlign.center,
                          style: textTheme.displaySmall,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: Text(
                          'Respira profundo. Estamos aquí para acompañarte paso a paso, a tu propio ritmo.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: CustomPaint(
                            size: const Size(76, 44),
                            painter: _SoftCloudPainter(opacity: 0.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                AppButton(
                  label: 'Continuar',
                  semanticsId: 'btn_continue',
                  semanticsLabel: 'Continuar a elegir Mi Día 1',
                  isLoading: auth.isLoading,
                  onPressed: _handleContinue,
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

class _SoftCloudPainter extends CustomPainter {
  const _SoftCloudPainter({required this.opacity});

  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: opacity);
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.14, h * 0.45, w * 0.78, h * 0.44),
          Radius.circular(h * 0.22),
        ),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.56, h * 0.40), radius: h * 0.36),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.34, h * 0.55), radius: h * 0.25),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.76, h * 0.56), radius: h * 0.27),
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SoftCloudPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}

class _LimeSparklePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2 - 2;
    final inner = r * 0.22;
    final path = Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + inner, cy - inner)
      ..lineTo(cx + r, cy)
      ..lineTo(cx + inner, cy + inner)
      ..lineTo(cx, cy + r)
      ..lineTo(cx - inner, cy + inner)
      ..lineTo(cx - r, cy)
      ..lineTo(cx - inner, cy - inner)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.accentLime);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
