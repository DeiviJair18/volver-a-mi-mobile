import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/curved_gradient_header.dart';

class InspirationScreen extends StatelessWidget {
  const InspirationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Column(
          children: [
            CurvedGradientHeader(
              padding: const EdgeInsets.fromLTRB(16, 10, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        identifier: 'btn_back_inspiration',
                        label: 'Volver a Inicio',
                        button: true,
                        child: IconButton(
                          onPressed: () => context.pop(),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.2,
                            ),
                            foregroundColor: AppColors.onPrimary,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Historias y videos',
                          style: textTheme.headlineLarge?.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      'Relatos reales y recursos recomendados para acompañarte.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onPrimary.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.pageMargin),
                children: [
                  // Serene "Próximamente" Hero Card
                  Semantics(
                    identifier: 'card_inspiration_coming_soon',
                    label:
                        'Próximamente: relatos reales y canales recomendados',
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.pageMargin),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.surfaceLow, AppColors.softPeach],
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.xl),
                        border: Border.all(color: AppColors.outlineVariant),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.softShadow,
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceLowest,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_circle_outline_rounded,
                              size: 34,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.charcoal,
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                            ),
                            child: Text(
                              'Espacio en preparación',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.accentLime,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Próximamente: relatos reales y canales recomendados',
                            textAlign: TextAlign.center,
                            style: textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Estamos curando historias inspiradoras, videos cortos y recursos de especialistas para acompañarte en cada etapa de tu proceso.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  Text('Lo que encontrarás aquí', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),

                  const _UpcomingSectionTile(
                    icon: Icons.auto_stories_rounded,
                    iconBg: AppColors.primaryContainer,
                    iconColor: AppColors.primary,
                    title: 'Relatos reales de sanación',
                    subtitle:
                        'Experiencias seleccionadas de personas que atravesaron el duelo amoroso.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _UpcomingSectionTile(
                    icon: Icons.ondemand_video_rounded,
                    iconBg: AppColors.softPeach,
                    iconColor: AppColors.onSecondary,
                    title: 'Videos y cápsulas de calma',
                    subtitle:
                        'Pausas guiadas, charlas breves y herramientas prácticas de bienestar.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _UpcomingSectionTile(
                    icon: Icons.podcasts_rounded,
                    iconBg: AppColors.softMint,
                    iconColor: AppColors.onAccentLime,
                    title: 'Canales y lecturas recomendadas',
                    subtitle:
                        'Referencias confiables curadas desde el panel de contenidos.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingSectionTile extends StatelessWidget {
  const _UpcomingSectionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(16),
      borderRadius: AppRadii.lg,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(AppRadii.regular),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
