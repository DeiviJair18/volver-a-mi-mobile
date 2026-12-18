import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';

class OnboardingBasicScreen extends StatelessWidget {
  const OnboardingBasicScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkStatusBar,
      child: Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Progress header 1/3
              Row(
                children: [
                  Semantics(
                    identifier: 'btn_onboarding_logout',
                    label: 'Cerrar sesión y volver',
                    button: true,
                    child: IconButton.outlined(
                      onPressed: () => auth.logout(),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceLowest,
                        side: const BorderSide(color: AppColors.outlineVariant),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      child: const LinearProgressIndicator(
                        value: 1 / 3,
                        minHeight: 8,
                        backgroundColor: AppColors.primaryContainer,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text('1/3', style: AppTheme.monoStyle()),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Cuéntanos un poco sobre ti', style: textTheme.headlineLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Esto nos ayuda a adaptar tus mensajes diarios y el apoyo de la IA.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              Expanded(
                child: SingleChildScrollView(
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
                        childAspectRatio: 3.1,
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

                      // Edad stepper (min 18, max 120 matching API)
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
                                  backgroundColor: AppColors.surfaceLow,
                                  foregroundColor: AppColors.onSurface,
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
                                  backgroundColor: AppColors.surfaceLow,
                                  foregroundColor: AppColors.onSurface,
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

              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Siguiente',
                semanticsId: 'btn_onboarding_next',
                onPressed: () => context.push('/onboarding/story'),
              ),
            ],
          ),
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
      child: Material(
        color: selected ? AppColors.primary : AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: selected
                  ? null
                  : Border.all(color: AppColors.outlineVariant),
              boxShadow: selected
                  ? const [
                      BoxShadow(
                        color: AppColors.softShadow,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? AppColors.onPrimary : AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
