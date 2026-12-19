import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';

class OnboardingBasicScreen extends StatelessWidget {
  const OnboardingBasicScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Curved Indigo/Lavender Header with Progress 1/3
            CurvedGradientHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        identifier: 'btn_onboarding_logout',
                        label: 'Cerrar sesión y volver',
                        button: true,
                        child: IconButton(
                          onPressed: () => auth.logout(),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.2,
                            ),
                            foregroundColor: AppColors.onPrimary,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          child: LinearProgressIndicator(
                            value: 1 / 3,
                            minHeight: 8,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.24,
                            ),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.accentLime,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          '1/3',
                          style: AppTheme.monoStyle(
                            color: AppColors.onPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Cuéntanos un poco sobre ti',
                    style: textTheme.headlineLarge?.copyWith(
                      color: AppColors.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Esto nos ayuda a adaptar tus mensajes diarios y el apoyo de la IA.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.onPrimary.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),

            // Form body on warm cream canvas
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.xl,
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Género
                    Text('Género', style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: AppSpacing.sm,
                      crossAxisSpacing: AppSpacing.sm,
                      childAspectRatio: 3.0,
                      children: AppConstants.genderOptions.map((option) {
                        final selected = auth.draftGender == option.value;
                        return _SelectablePillChip(
                          label: option.label,
                          selected: selected,
                          semanticsId: 'chip_gender_${option.value}',
                          onTap: () =>
                              auth.updateDraftBasic(gender: option.value),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Edad stepper (min 18, max 120)
                    Text('Edad', style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Semantics(
                            identifier: 'btn_age_decrease',
                            label: 'Disminuir edad',
                            button: true,
                            child: IconButton(
                              onPressed: auth.draftAge > 18
                                  ? () => auth.updateDraftBasic(
                                      age: auth.draftAge - 1,
                                    )
                                  : null,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.primaryContainer,
                                foregroundColor: AppColors.primary,
                              ),
                              icon: const Icon(Icons.remove_rounded),
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${auth.draftAge}',
                                style: textTheme.headlineLarge?.copyWith(
                                  color: AppColors.primary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'años',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          Semantics(
                            identifier: 'btn_age_increase',
                            label: 'Aumentar edad',
                            button: true,
                            child: IconButton(
                              onPressed: auth.draftAge < 120
                                  ? () => auth.updateDraftBasic(
                                      age: auth.draftAge + 1,
                                    )
                                  : null,
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.primaryContainer,
                                foregroundColor: AppColors.primary,
                              ),
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Tiempo desde la ruptura
                    Text(
                      '¿Hace cuánto fue tu ruptura?',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: AppConstants.breakupTimeframeOptions.map((
                        option,
                      ) {
                        final selected =
                            auth.draftBreakupTimeframe == option.value;
                        return _SelectablePillChip(
                          label: option.label,
                          selected: selected,
                          semanticsId: 'chip_breakup_${option.value}',
                          onTap: () => auth.updateDraftBasic(
                            breakupTimeframe: option.value,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            // Footer CTA
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.sm,
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                ),
                child: AppButton(
                  label: 'Siguiente',
                  semanticsId: 'btn_onboarding_next',
                  onPressed: () => context.push('/onboarding/story'),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _SelectablePillChip extends StatelessWidget {
  const _SelectablePillChip({
    required this.label,
    required this.selected,
    required this.semanticsId,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final String semanticsId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: semanticsId,
      label: label,
      selected: selected,
      button: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primary, Color(0xFF7B7DF2)],
                )
              : null,
          color: selected ? null : AppColors.surfaceLowest,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
            width: selected ? 1.4 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? AppColors.primaryShadow
                  : const Color(0x0D5B5CE6),
              blurRadius: selected ? 12 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected ? AppColors.onPrimary : AppColors.onSurface,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
