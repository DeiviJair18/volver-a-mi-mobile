import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/challenges_provider.dart';
import '../../services/haptics_service.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/curved_gradient_header.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final userId = context.read<AuthProvider>().user?.id;
      context.read<ChallengesProvider>().load(userId: userId, force: true);
    });
  }

  int _currentDayNumber(AuthProvider auth) {
    final user = auth.user;
    if (user == null) return 1;
    if (user.daysUntilStart > 0) return 1;
    return (user.daysSinceStart ?? 1).clamp(1, 90);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final challenges = context.watch<ChallengesProvider>();
    final textTheme = Theme.of(context).textTheme;

    final rawDay = _currentDayNumber(auth);
    final gridCurrentDay = rawDay.clamp(1, 15);
    final todayChallenge = challenges.challengeForDay(gridCurrentDay);
    final isTodayDone = challenges.isCompleted(gridCurrentDay);
    final visibleCompletedCount = challenges.completedCountUpTo(gridCurrentDay);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Column(
          children: [
            // Curved Indigo/Lavender Header with translucent bubbles
            CurvedGradientHeader(
              padding: const EdgeInsets.fromLTRB(16, 10, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        identifier: 'btn_back_challenges',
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
                          'Mis retos',
                          style: textTheme.headlineLarge?.copyWith(
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentLime,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Text(
                          '$visibleCompletedCount/15 hechos',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.onAccentLime,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      'Pequeñas acciones diarias que construyen tu calma y autonomía.',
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
                  // 1) Charcoal Milestone Card (#1B1C20)
                  _MilestonesCharcoalCard(
                    currentDay: rawDay,
                    completedCount: visibleCompletedCount,
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // 2) Floating Indigo Card "Hoy · Día X" with Circular Lime Action Button
                  Semantics(
                    identifier: 'card_today_challenge',
                    label: 'Hoy Día $rawDay: ${todayChallenge.title}',
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.primary, Color(0xFF7476F0)],
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.xl),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.primaryShadow,
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Text(
                                    'Hoy · Día $rawDay',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.onPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  todayChallenge.title,
                                  style: textTheme.headlineMedium?.copyWith(
                                    color: AppColors.onPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  todayChallenge.description,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.onPrimary.withValues(
                                      alpha: 0.92,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Semantics(
                            identifier: 'btn_complete_today_challenge',
                            label: isTodayDone
                                ? 'Reto de hoy completado'
                                : 'Marcar reto de hoy como completado',
                            button: true,
                            child: Material(
                              color: AppColors.accentLime,
                              shape: const CircleBorder(),
                              elevation: 3,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () async {
                                  await challenges.toggleDay(gridCurrentDay);
                                  if (!context.mounted) return;
                                  final nowDone = challenges.isCompleted(
                                    gridCurrentDay,
                                  );
                                  if (nowDone) {
                                    HapticsService.instance.mediumImpact();
                                  } else {
                                    HapticsService.instance.lightImpact();
                                  }
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          nowDone
                                              ? '¡Reto del Día $gridCurrentDay completado!'
                                              : 'Reto del Día $gridCurrentDay marcado como pendiente.',
                                        ),
                                      ),
                                    );
                                },
                                child: SizedBox(
                                  width: 54,
                                  height: 54,
                                  child: Icon(
                                    isTodayDone
                                        ? Icons.check_rounded
                                        : Icons.arrow_forward_rounded,
                                    color: AppColors.onAccentLime,
                                    size: 26,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // 3) Interactive 15-day Grid
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Plan de 15 días', style: textTheme.titleMedium),
                      if (challenges.isLoading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        )
                      else
                        Text(
                          'Toca un día para actualizar',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  if (challenges.isPersonalized) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Semantics(
                          identifier: 'badge_personalized_challenges',
                          label: 'Retos adaptados a tu historia',
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer.withValues(
                                alpha: 0.85,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadii.pill,
                              ),
                              border: Border.all(
                                color: AppColors.primary.withValues(
                                  alpha: 0.18,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 13,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Adaptados a tu historia',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Semantics(
                          identifier: 'btn_regenerate_challenges',
                          label: 'Actualizar retos según tu historia',
                          button: true,
                          child: TextButton.icon(
                            onPressed: challenges.isRegenerating
                                ? null
                                : () async {
                                    HapticsService.instance.lightImpact();
                                    final ok = await challenges.regenerate();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            ok
                                                ? 'Actualizamos tus retos según tu etapa actual.'
                                                : (challenges.errorMessage ??
                                                      'No pudimos actualizar los retos ahora.'),
                                          ),
                                        ),
                                      );
                                  },
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                            ),
                            icon: challenges.isRegenerating
                                ? const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.8,
                                      color: AppColors.primary,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 15),
                            label: Text(
                              challenges.isRegenerating
                                  ? 'Actualizando...'
                                  : 'Renovar',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),

                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 15,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.02,
                        ),
                    itemBuilder: (context, index) {
                      final day = index + 1;
                      final item = challenges.challengeForDay(day);
                      final isToday = day == gridCurrentDay;
                      final isFuture = day > gridCurrentDay;
                      final completed = !isFuture && challenges.isCompleted(day);

                      return _ChallengeDayTile(
                        day: day,
                        title: item.title,
                        completed: completed,
                        isToday: isToday,
                        isFuture: isFuture,
                        onTap: () {
                          if (isFuture) {
                            HapticsService.instance.selectionClick();
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'El Día $day se desbloqueará conforme avances en tu proceso.',
                                  ),
                                ),
                              );
                            return;
                          }
                          final willComplete = !challenges.isCompleted(day);
                          if (willComplete) {
                            HapticsService.instance.mediumImpact();
                          } else {
                            HapticsService.instance.lightImpact();
                          }
                          challenges.toggleDay(day);
                        },
                      );
                    },
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Compact Legend
                  Wrap(
                    spacing: 14,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: const [
                      _LegendDot(
                        color: AppColors.accentLime,
                        label: 'Hoy / Hecho',
                      ),
                      _LegendDot(
                        color: AppColors.secondary,
                        label: 'Pendiente',
                      ),
                      _LegendDot(color: AppColors.outline, label: 'Próximo'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _MilestonesCharcoalCard extends StatelessWidget {
  const _MilestonesCharcoalCard({
    required this.currentDay,
    required this.completedCount,
  });

  final int currentDay;
  final int completedCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final nextMilestone = ChallengesProvider.milestones.firstWhere(
      (m) => currentDay <= m,
      orElse: () => 90,
    );
    final progress = (currentDay / 90).clamp(0.05, 1.0);

    return Semantics(
      identifier: 'card_challenges_milestones',
      label: 'Hitos del proceso de 15 a 90 días',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hitos de tu proceso',
                      style: textTheme.labelMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Próxima meta: $nextMilestone días',
                      style: textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.charcoalSurface,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(
                      color: AppColors.accentLime.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    'Día $currentDay',
                    style: AppTheme.monoStyle(
                      color: AppColors.accentLime,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: AppColors.charcoalSurface,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.accentLime,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: ChallengesProvider.milestones.map((milestone) {
                final reached = currentDay >= milestone;
                final isNext = milestone == nextMilestone;

                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: reached
                        ? AppColors.accentLime
                        : isNext
                        ? AppColors.charcoalSurface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: isNext && !reached
                        ? Border.all(
                            color: AppColors.accentLime.withValues(alpha: 0.7),
                          )
                        : null,
                  ),
                  child: Text(
                    '$milestone',
                    style: AppTheme.monoStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: reached
                          ? AppColors.onAccentLime
                          : isNext
                          ? AppColors.accentLime
                          : Colors.white60,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Text(
              '$completedCount retos completados en este ciclo · Paso a paso',
              style: textTheme.labelSmall?.copyWith(color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChallengeDayTile extends StatelessWidget {
  const _ChallengeDayTile({
    required this.day,
    required this.title,
    required this.completed,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final int day;
  final String title;
  final bool completed;
  final bool isToday;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isPending = !completed && !isToday && !isFuture;

    Color bgColor;
    if (isToday && !completed) {
      bgColor = AppColors.accentLime;
    } else if (completed) {
      bgColor = AppColors.tertiaryContainer;
    } else if (isFuture) {
      bgColor = AppColors.surfaceContainer;
    } else {
      bgColor = AppColors.surfaceLowest;
    }

    Widget tileBody = Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: isPending
            ? null
            : Border.all(
                color: isToday
                    ? AppColors.accentLime
                    : completed
                    ? AppColors.primaryContainer
                    : AppColors.outlineVariant.withValues(alpha: 0.6),
                width: isToday ? 1.8 : 1.1,
              ),
        boxShadow: isToday || completed
            ? const [
                BoxShadow(
                  color: AppColors.softShadow,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$day',
                style: textTheme.headlineMedium?.copyWith(
                  color: isFuture
                      ? AppColors.outline
                      : isToday && !completed
                      ? AppColors.onAccentLime
                      : AppColors.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (completed)
                Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: AppColors.accentLime,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: AppColors.onAccentLime,
                  ),
                )
              else if (isToday)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.charcoal,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    'Hoy',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.accentLime,
                      fontSize: 10,
                    ),
                  ),
                )
              else if (isPending)
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: AppColors.secondary,
                    shape: BoxShape.circle,
                  ),
                )
              else
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: AppColors.outline,
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isToday && completed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    'Hoy',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: isFuture
                      ? AppColors.outline
                      : isToday && !completed
                      ? AppColors.onAccentLime
                      : AppColors.onSurfaceVariant,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (isPending) {
      tileBody = CustomPaint(
        painter: _DashedRRectPainter(
          color: AppColors.tertiary.withValues(alpha: 0.7),
          radius: AppRadii.md,
        ),
        child: tileBody,
      );
    }

    return Semantics(
      identifier: 'challenge_day_$day',
      label:
          'Reto día $day: $title (${completed
              ? 'completado'
              : isToday
              ? 'hoy'
              : isFuture
              ? 'bloqueado'
              : 'pendiente'})',
      button: !isFuture,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.md),
          child: tileBody,
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }
}
