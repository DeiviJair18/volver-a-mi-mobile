import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../models/daily_checkin.dart';
import '../../models/inspiration_item.dart';
import '../../models/lesson.dart';
import '../../providers/auth_provider.dart';
import '../../providers/challenges_provider.dart';
import '../../providers/home_provider.dart';
import '../../services/haptics_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';
import '../../widgets/mascot_widget.dart';
import '../../widgets/mood_pill.dart';
import '../inspiration/inspiration_player_screen.dart';
import '../sos/sos_pause_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const _shortMonthsEs = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  static const _weekDays = [
    ('l', 'L'),
    ('m', 'M'),
    ('x', 'X'),
    ('j', 'J'),
    ('v', 'V'),
    ('s', 'S'),
    ('d', 'D'),
  ];

  Timer? _updatesTimer;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _quoteCardKey = GlobalKey();
  final GlobalKey _lessonsSectionKey = GlobalKey();
  final GlobalKey _dailyMediaSectionKey = GlobalKey();
  HomeProvider? _observedHomeProvider;

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addObserver(this);
      _startUpdatesTimer();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final home = context.read<HomeProvider>();
        if (home.dailyMessage == null && !home.isLoading) {
          home.loadDashboard();
        } else {
          home.syncAdminUpdates();
        }
        final userId = context.read<AuthProvider>().user?.id;
        context.read<ChallengesProvider>().load(userId: userId);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<HomeProvider>();
    if (_observedHomeProvider != provider) {
      _observedHomeProvider?.removeListener(_onHomeProviderChanged);
      _observedHomeProvider = provider;
      _observedHomeProvider?.addListener(_onHomeProviderChanged);
      _onHomeProviderChanged();
    }
  }

  void _onHomeProviderChanged() {
    if (!mounted) return;
    final target = _observedHomeProvider?.consumeNotificationTarget();
    if (target == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _navigateToNotificationTarget(target);
    });
  }

  Future<void> _navigateToNotificationTarget(
    NotificationTapTarget target,
  ) async {
    final home = context.read<HomeProvider>();

    if (target.kind == 'media') {
      await _scrollToKey(_dailyMediaSectionKey);
      if (!mounted || home.dailyMedia.isEmpty) return;
      final item = target.itemId != null
          ? home.dailyMedia.firstWhere(
              (m) => m.id == target.itemId,
              orElse: () => home.dailyMedia.first,
            )
          : home.dailyMedia.first;
      await _openDailyMedia(item);
      return;
    }

    if (target.kind == 'lesson') {
      await _scrollToKey(_lessonsSectionKey);
      if (!mounted || home.lessons.isEmpty) return;
      final lesson = target.itemId != null
          ? home.lessons.firstWhere(
              (l) => l.id == target.itemId,
              orElse: () => home.lessons.first,
            )
          : home.lessons.first;
      _openLessonSheet(lesson);
      return;
    }

    if (target.kind == 'quote') {
      await _scrollToKey(_quoteCardKey);
    }
  }

  Future<void> _scrollToKey(GlobalKey key) async {
    final targetContext = key.currentContext;
    if (targetContext == null) return;
    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      alignment: 0.12,
    );
  }

  void _startUpdatesTimer() {
    _updatesTimer?.cancel();
    _updatesTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      context.read<HomeProvider>().syncAdminUpdates();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.autoLoad) return;
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        context.read<HomeProvider>().syncAdminUpdates();
      }
      _startUpdatesTimer();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _updatesTimer?.cancel();
    }
  }

  @override
  void dispose() {
    _updatesTimer?.cancel();
    _observedHomeProvider?.removeListener(_onHomeProviderChanged);
    _scrollController.dispose();
    if (widget.autoLoad) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }

  String _greetingForTime() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Buenos días';
    if (hour < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  String _formatStartDate(DateTime? date) {
    if (date == null) return 'Hoy';
    return '${date.day} ${_shortMonthsEs[date.month - 1]}';
  }

  Set<int> _checkedWeekdaysThisWeek(List<DailyCheckinModel> checkins) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));

    final result = <int>{};
    for (final checkin in checkins) {
      final rawDate = checkin.checkinDate ?? checkin.createdAt;
      if (rawDate == null) continue;
      final normalized = DateTime(rawDate.year, rawDate.month, rawDate.day);
      if (!normalized.isBefore(monday) && !normalized.isAfter(sunday)) {
        result.add(normalized.weekday); // 1=Mon .. 7=Sun
      }
    }
    return result;
  }

  Future<void> _refresh() async {
    await Future.wait([
      context.read<AuthProvider>().refreshMe(),
      context.read<HomeProvider>().loadDashboard(),
    ]);
  }

  void _openMoodSheet() {
    context.read<HomeProvider>().clearCheckinError();
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _CheckinBottomSheet(),
    ).then((saved) {
      if (saved == true && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Estado de ánimo guardado para hoy.'),
            ),
          );
      }
    });
  }

  void _openBreathingModal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _BreathingExerciseModal(),
    );
  }

  void _openLessonSheet(LessonModel lesson) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LessonDetailSheet(
        lesson: lesson,
        formattedDate: lesson.publishDate != null
            ? _formatStartDate(lesson.publishDate)
            : null,
      ),
    );
  }

  Future<void> _openDailyMedia(InspirationItemModel item) async {
    if (item.hasEmbed) {
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        await router.push('/home/inspiration/player', extra: item);
      } else {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => InspirationPlayerScreen(item: item),
          ),
        );
      }
      return;
    }

    final rawUrl = (item.url ?? '').trim();
    final uri = Uri.tryParse(rawUrl);
    if (rawUrl.isEmpty || uri == null || !uri.hasScheme) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Este recurso todavía no tiene un enlace válido.'),
            ),
          );
      }
      return;
    }

    try {
      var launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!launched && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'No encontramos una aplicación o navegador para abrir este enlace.',
              ),
            ),
          );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('No pudimos abrir el enlace en este dispositivo.'),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final home = context.watch<HomeProvider>();
    final challenges = context.watch<ChallengesProvider>();
    final user = auth.user;
    final textTheme = Theme.of(context).textTheme;

    final daysUntilStart = user?.daysUntilStart ?? 0;
    final isUpcoming = daysUntilStart > 0;
    final dayNumber = (user?.daysSinceStart ?? home.dailyMessage?.dayNumber ?? 1)
        .clamp(1, 9999);
    final challengeDay = isUpcoming ? 1 : dayNumber.clamp(1, 15);
    final todayChallenge = challenges.challengeForDay(challengeDay);
    final miniChallengeDone = challenges.isCompleted(challengeDay);
    final progressRatio = isUpcoming ? 0.08 : (dayNumber / 30).clamp(0.05, 1.0);
    final checkedWeekdays = _checkedWeekdaysThisWeek(home.checkins);
    final todayWeekday = DateTime.now().weekday;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.section,
                AppSpacing.pageMargin,
                AppSpacing.section,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Greeting Header + Mood Pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greetingForTime(),
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Hola, ${user?.firstName ?? 'tú'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.headlineLarge,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      MoodPill(
                        moodValue: home.currentMood,
                        onTap: _openMoodSheet,
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Primary Indigo Progress Card with small corner mascot
                  Semantics(
                    identifier: 'card_journey_progress',
                    label: isUpcoming
                        ? 'Tu proceso comienza en $daysUntilStart días'
                        : 'Día $dayNumber de tu cambio',
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadii.xl),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.softShadow,
                            blurRadius: 20,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(
                              AppSpacing.pageMargin,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 76),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryContainer,
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.pill,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isUpcoming
                                                  ? Icons.schedule_rounded
                                                  : Icons.auto_awesome_rounded,
                                              size: 16,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              isUpcoming
                                                  ? 'Próximo inicio'
                                                  : 'Tu proceso',
                                              style: textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: AppColors
                                                        .onPrimaryContainer,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      Text(
                                        isUpcoming
                                            ? 'Tu proceso comienza en $daysUntilStart ${daysUntilStart == 1 ? 'día' : 'días'}'
                                            : 'Día $dayNumber de tu cambio',
                                        style: textTheme.displaySmall?.copyWith(
                                          color: AppColors.onPrimary,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        isUpcoming
                                            ? 'Mientras llega tu Día 1, ya puedes registrar cómo te sientes y conversar con tu IA.'
                                            : 'Cada día que te eliges suma fuerza y claridad.',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: AppColors.onPrimary.withValues(
                                            alpha: 0.92,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                  child: LinearProgressIndicator(
                                    value: progressRatio,
                                    minHeight: 8,
                                    backgroundColor: AppColors.onPrimary
                                        .withValues(alpha: 0.2),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          AppColors.accentLime,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Inicio: ${_formatStartDate(user?.journeyStartDate)}',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                                    Text(
                                      isUpcoming
                                          ? 'Preparando tu Día 1'
                                          : 'Meta 30 días',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: _InteractiveHomeMascot(
                              mood: mascotMoodFromCheckin(home.currentMood),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Compact "Tu semana" 7-day check-in streak row
                  Semantics(
                    identifier: 'section_weekly_checkins',
                    label: 'Tu semana de check-ins emocionales',
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      borderRadius: AppRadii.lg,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Tu semana', style: textTheme.titleMedium),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                                child: Text(
                                  '${checkedWeekdays.length}/7 días',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(_weekDays.length, (index) {
                              final weekdayNumber = index + 1;
                              final (code, letter) = _weekDays[index];
                              final hasCheckin = checkedWeekdays.contains(
                                weekdayNumber,
                              );
                              final isToday = weekdayNumber == todayWeekday;

                              return Semantics(
                                identifier: 'week_day_$code',
                                label:
                                    'Día $letter ${hasCheckin ? 'completado' : 'pendiente'}',
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: hasCheckin
                                        ? AppColors.primary
                                        : isToday
                                        ? AppColors.primaryContainer
                                        : AppColors.surface,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isToday
                                          ? AppColors.accentLime
                                          : hasCheckin
                                          ? AppColors.primary
                                          : AppColors.outlineVariant,
                                      width: isToday ? 2.2 : 1.0,
                                    ),
                                  ),
                                  child: Text(
                                    letter,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: hasCheckin
                                          ? AppColors.onPrimary
                                          : isToday
                                          ? AppColors.onPrimaryContainer
                                          : AppColors.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Coral Daily Message Card
                  Semantics(
                    key: _quoteCardKey,
                    identifier: 'card_daily_message',
                    label: 'Mensaje del día',
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.pageMargin),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(AppRadii.xl),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.softShadow,
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.wb_sunny_rounded,
                                    color: AppColors.onSecondary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Mensaje del día',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.onSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceLowest.withValues(
                                    alpha: 0.42,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                                child: Text(
                                  (home.dailyMessage?.isFromAdmin ?? false)
                                      ? 'Del creador'
                                      : 'Para ti',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (home.isLoading && home.dailyMessage == null)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: LinearProgressIndicator(
                                color: AppColors.onSecondary,
                                backgroundColor: Colors.white38,
                              ),
                            )
                          else ...[
                            if (home.dailyMessage?.title != null &&
                                home.dailyMessage!.title!.trim().isNotEmpty) ...[
                              Text(
                                home.dailyMessage!.title!.trim(),
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.onSecondary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                            ],
                            Text(
                              '“${home.dailyMessage?.message ?? 'Hoy no tienes que tener todo resuelto; darte permiso de respirar ya es avanzar.'}”',
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.onSecondary,
                                height: 1.45,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isUpcoming
                                    ? 'Preparado para acompañarte hoy'
                                    : 'Guardado para tu día ${home.dailyMessage?.dayNumber ?? dayNumber}',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.onSecondary,
                                ),
                              ),
                              Semantics(
                                identifier: 'btn_favorite_daily',
                                label: (home.dailyMessage?.isFavorite ?? false)
                                    ? 'Quitar de favoritos'
                                    : 'Guardar mensaje del día en favoritos',
                                button: true,
                                child: IconButton(
                                  onPressed: home.dailyMessage == null
                                      ? null
                                      : () {
                                          HapticsService.instance.lightImpact();
                                          home.toggleFavorite();
                                        },
                                  icon: Icon(
                                    (home.dailyMessage?.isFavorite ?? false)
                                        ? Icons.favorite_rounded
                                        : Icons.favorite_border_rounded,
                                    color: AppColors.onSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Compact "Mini reto del día" card synced with Mis Retos (ChallengesProvider)
                  Semantics(
                    identifier: 'card_mini_challenge',
                    label: 'Mini reto del día',
                    child: Material(
                      color: AppColors.softMint,
                      borderRadius: BorderRadius.circular(AppRadii.lg),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        onTap: () => context.push('/home/challenges'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                            border: Border.all(
                              color: AppColors.accentLime,
                              width: 1.4,
                            ),
                          ),
                          child: Row(
                            children: [
                              Semantics(
                                identifier: 'checkbox_mini_challenge',
                                label: 'Completar mini reto del día',
                                checked: miniChallengeDone,
                                child: Checkbox(
                                  value: miniChallengeDone,
                                  activeColor: AppColors.onAccentLime,
                                  checkColor: AppColors.accentLime,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  onChanged: (_) {
                                    final willComplete = !miniChallengeDone;
                                    if (willComplete) {
                                      HapticsService.instance.mediumImpact();
                                    } else {
                                      HapticsService.instance.lightImpact();
                                    }
                                    challenges.toggleDay(challengeDay);
                                  },
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          'Mini reto del día',
                                          style: textTheme.labelMedium
                                              ?.copyWith(
                                                color: AppColors.onAccentLime,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        if (miniChallengeDone) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.accentLime,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    AppRadii.pill,
                                                  ),
                                            ),
                                            child: Text(
                                              '¡Hecho!',
                                              style: textTheme.labelSmall
                                                  ?.copyWith(
                                                    color:
                                                        AppColors.onAccentLime,
                                                    fontSize: 11,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      todayChallenge.description,
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.onSurface,
                                        decoration: miniChallengeDone
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Semantics(
                                identifier: 'btn_open_challenges',
                                label: 'Ver todos mis retos',
                                button: true,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.charcoal,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Mis retos',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.accentLime,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 13,
                                        color: AppColors.accentLime,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  if (home.lessons.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Semantics(
                      key: _lessonsSectionKey,
                      identifier: 'section_creator_lessons',
                      label: 'Lecciones del creador',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Lecciones del creador',
                                style: textTheme.titleMedium,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                                child: Text(
                                  '${home.lessons.length}',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ...home.lessons.take(5).map((lesson) {
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: AppCard(
                                borderRadius: AppRadii.lg,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                semanticsId: 'card_lesson_${lesson.id}',
                                semanticsLabel: lesson.displayTitle,
                                onTap: () => _openLessonSheet(lesson),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.lightbulb_outline_rounded,
                                        color: AppColors.primary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            lesson.displayTitle,
                                            style: textTheme.titleMedium,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            lesson.content,
                                            style: textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                  height: 1.4,
                                                ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Padding(
                                      padding: EdgeInsets.only(top: 8),
                                      child: Icon(
                                        Icons.chevron_right_rounded,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],

                  if (home.dailyMedia.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Semantics(
                      key: _dailyMediaSectionKey,
                      identifier: 'section_daily_media',
                      label: 'Videos y publicaciones compartidos hoy',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Compartido hoy',
                                style: textTheme.titleMedium,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.softMint,
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                  border: Border.all(
                                    color: AppColors.accentLime,
                                  ),
                                ),
                                child: Text(
                                  'Solo hoy · ${home.dailyMedia.length}',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.onAccentLime,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ...home.dailyMedia.map((mediaItem) {
                            final platform =
                                mediaItem.platformLabel ?? 'Video';
                            final hasThumb =
                                mediaItem.thumbnailUrl != null &&
                                mediaItem.thumbnailUrl!.trim().isNotEmpty;
                            final note = mediaItem.summary?.trim() ?? '';

                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: AppCard(
                                borderRadius: AppRadii.lg,
                                padding: const EdgeInsets.all(12),
                                semanticsId: 'card_daily_media_${mediaItem.id}',
                                semanticsLabel:
                                    '$platform de hoy: ${mediaItem.title}',
                                onTap: () => _openDailyMedia(mediaItem),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: SizedBox(
                                        width: 76,
                                        height: 76,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            if (hasThumb)
                                              Image.network(
                                                mediaItem.thumbnailUrl!.trim(),
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, _, _) =>
                                                    _DailyMediaThumbFallback(
                                                      platform: platform,
                                                    ),
                                              )
                                            else
                                              _DailyMediaThumbFallback(
                                                platform: platform,
                                              ),
                                            Center(
                                              child: Container(
                                                width: 32,
                                                height: 32,
                                                decoration: BoxDecoration(
                                                  color: AppColors.charcoal
                                                      .withValues(alpha: 0.72),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  mediaItem.isInstagramPost
                                                      ? Icons.photo_outlined
                                                      : Icons
                                                            .play_arrow_rounded,
                                                  color: AppColors.accentLime,
                                                  size:
                                                      mediaItem.isInstagramPost
                                                      ? 17
                                                      : 20,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.softPeach,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppRadii.pill,
                                                      ),
                                                ),
                                                child: Text(
                                                  platform,
                                                  style: textTheme.labelSmall
                                                      ?.copyWith(
                                                        color: AppColors
                                                            .onSecondary,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 11,
                                                      ),
                                                ),
                                              ),
                                              if (mediaItem.hasEmbed) ...[
                                                const SizedBox(width: 6),
                                                Text(
                                                  'Ver aquí',
                                                  style: textTheme.labelSmall
                                                      ?.copyWith(
                                                        color:
                                                            AppColors.primary,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 11,
                                                      ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            mediaItem.title,
                                            style: textTheme.titleMedium
                                                ?.copyWith(fontSize: 15),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (note.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              note,
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: AppColors
                                                        .onSurfaceVariant,
                                                    height: 1.35,
                                                  ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      mediaItem.hasEmbed
                                          ? Icons.play_circle_fill_rounded
                                          : Icons.open_in_new_rounded,
                                      color: AppColors.primary,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],

                  if (home.lessons.isEmpty && home.dailyMedia.isEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Semantics(
                      identifier: 'card_daily_creator_empty',
                      label:
                          'Del creador hoy: aún no hay lecciones ni videos nuevos hoy',
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withValues(
                            alpha: 0.45,
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          children: [
                            const MascotWidget(
                              variant: MascotVariant.homeCorner,
                              mood: MascotMood.sleepy,
                              size: 46,
                              animate: false,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Del creador hoy',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: AppColors.onPrimaryContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Aún no hay lecciones ni videos nuevos hoy. Vuelve más tarde.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.onSurfaceVariant,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  if (home.errorMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      home.errorMessage!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],

                  const SizedBox(height: AppSpacing.xl),

                  // Quick Access Cards
                  Text('Accesos rápidos', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: AppCard(
                            borderRadius: AppRadii.lg,
                            padding: const EdgeInsets.all(16),
                            semanticsId: 'card_quick_ai',
                            semanticsLabel: 'Hablar con IA',
                            onTap: () => context.go('/ai-chat'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Hablar con IA',
                                      style: textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Desahógate ahora',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppCard(
                            borderRadius: AppRadii.lg,
                            padding: const EdgeInsets.all(16),
                            semanticsId: 'card_quick_community',
                            semanticsLabel: 'Leer historias',
                            onTap: () => context.go('/community'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    color: AppColors.secondaryContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.forum_outlined,
                                    color: AppColors.onSecondaryContainer,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Leer historias',
                                      style: textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'No estás solo/a',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Quick Access: "Pausa SOS / Antes de escribirle"
                  AppCard(
                    borderRadius: AppRadii.lg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    color: AppColors.softPeach.withValues(alpha: 0.72),
                    semanticsId: 'card_quick_sos',
                    semanticsLabel: 'Pausa SOS: antes de escribirle',
                    onTap: () {
                      HapticsService.instance.lightImpact();
                      final router = GoRouter.maybeOf(context);
                      if (router != null) {
                        router.push('/home/sos');
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SosPauseScreen(),
                          ),
                        );
                      }
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceLowest,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.pause_circle_outline_rounded,
                            color: AppColors.onSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pausa SOS · Antes de escribirle',
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.onSecondary,
                                ),
                              ),
                              Text(
                                'Respira 60 s y elige con calma antes de enviar un mensaje',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.onSecondary,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Quick Access: "Respirar 1 min" guided modal trigger
                  AppCard(
                    borderRadius: AppRadii.lg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    color: AppColors.surfaceLow,
                    semanticsId: 'card_quick_breathe',
                    semanticsLabel: 'Respirar 1 min',
                    onTap: _openBreathingModal,
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.surfaceLowest,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.air_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Respirar 1 min',
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.onTertiaryContainer,
                                ),
                              ),
                              Text(
                                'Pausa serena: inhala, sostén y exhala',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.accentLime,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: AppColors.onAccentLime,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Quick Access: "Historia del creador" (Interactive Book)
                  Semantics(
                    identifier: 'card_quick_my_story',
                    label:
                        'Historia del creador: cómo nació esta app, 11 capítulos',
                    button: true,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.charcoal, Color(0xFF2D2E46)],
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          onTap: () => context.push('/home/story'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accentLime,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.menu_book_rounded,
                                    color: AppColors.onAccentLime,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Historia del creador',
                                        style: textTheme.titleMedium?.copyWith(
                                          color: AppColors.onPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Cómo nació esta app · 11 capítulos',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: Colors.white.withValues(
                                            alpha: 0.82,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.accentLime,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Quick Access: "Canales y Videos"
                  Semantics(
                    identifier: 'card_quick_inspiration',
                    label:
                        'Canales y Videos: videos y canales recomendados para ti',
                    button: true,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primaryContainer,
                            AppColors.softPeach,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        border: Border.all(color: AppColors.outlineVariant),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.softShadow,
                            blurRadius: 14,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          onTap: () => context.push('/home/inspiration'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    color: AppColors.surfaceLowest,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.play_lesson_rounded,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Canales y Videos',
                                        style: textTheme.titleMedium?.copyWith(
                                          color: AppColors.onSurface,
                                        ),
                                      ),
                                      Text(
                                        'Videos y canales recomendados',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: AppColors.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _CheckinBottomSheet extends StatefulWidget {
  const _CheckinBottomSheet();

  @override
  State<_CheckinBottomSheet> createState() => _CheckinBottomSheetState();
}

class _CheckinBottomSheetState extends State<_CheckinBottomSheet> {
  late String _selectedMood;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final home = context.read<HomeProvider>();
    _selectedMood = home.currentMood;
    _noteController = TextEditingController(
      text: home.latestCheckin?.note ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final home = context.read<HomeProvider>();
    final ok = await home.saveCheckin(
      mood: _selectedMood,
      note: _noteController.text,
    );
    if (!mounted) return;
    if (ok) {
      HapticsService.instance.mediumImpact();
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.sheetGradient,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.xl,
        AppSpacing.pageMargin,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.pageMargin,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('¿Cómo te sientes hoy?', style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Registrar tu estado emocional te ayuda a observar tu progreso con compasión.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppConstants.moodOptions.map((option) {
                final selected = _selectedMood == option.value;
                return Semantics(
                  identifier: 'chip_mood_${option.value}',
                  label: option.label,
                  selected: selected,
                  button: true,
                  child: ChoiceChip(
                    label: Text('${option.emoji} ${option.label}'),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    labelStyle: textTheme.labelMedium?.copyWith(
                      color: selected
                          ? AppColors.onPrimary
                          : AppColors.onSurface,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      side: BorderSide(
                        color: selected
                            ? AppColors.primary
                            : AppColors.outlineVariant,
                      ),
                    ),
                    onSelected: (_) {
                      HapticsService.instance.selectionClick();
                      home.clearCheckinError();
                      setState(() => _selectedMood = option.value);
                    },
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              identifier: 'input_checkin_note',
              label: 'Nota emocional opcional',
              textField: true,
              child: TextField(
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Añade una nota breve si lo deseas...',
                ),
              ),
            ),
            if (home.checkinErrorMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                identifier: 'label_checkin_error',
                label: home.checkinErrorMessage!,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadii.regular),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          home.checkinErrorMessage!,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.error,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Guardar estado de ánimo',
              semanticsId: 'btn_save_checkin',
              isLoading: home.isSavingCheckin,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _BreathingExerciseModal extends StatefulWidget {
  const _BreathingExerciseModal();

  @override
  State<_BreathingExerciseModal> createState() =>
      _BreathingExerciseModalState();
}

class _BreathingExerciseModalState extends State<_BreathingExerciseModal> {
  static const int _totalSeconds = 60;
  static const int _phaseSeconds = 4; // 4s inhala, 4s sostén, 4s exhala

  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _isRunning = true;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isRunning) return;
      final previousPhase = _phaseIndex;
      var completedNow = false;
      var phaseChanged = false;
      setState(() {
        if (_elapsedSeconds < _totalSeconds) {
          _elapsedSeconds++;
          if (_elapsedSeconds >= _totalSeconds) {
            _isRunning = false;
            _timer?.cancel();
            completedNow = true;
          } else if (_phaseIndex != previousPhase) {
            phaseChanged = true;
          }
        } else {
          _isRunning = false;
          _timer?.cancel();
        }
      });
      if (completedNow) {
        HapticsService.instance.mediumImpact();
      } else if (phaseChanged) {
        HapticsService.instance.breathingPhasePulse();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _remainingSeconds =>
      (_totalSeconds - _elapsedSeconds).clamp(0, _totalSeconds);

  int get _phaseIndex => (_elapsedSeconds ~/ _phaseSeconds) % 3;

  String get _phaseTitle {
    if (_remainingSeconds == 0) return '¡Muy bien! Pausa completada';
    return switch (_phaseIndex) {
      0 => 'Inhala suavemente...',
      1 => 'Sostén el aire...',
      _ => 'Exhala despacio...',
    };
  }

  MascotMood get _mascotMood {
    if (_remainingSeconds == 0) return MascotMood.happy;
    return switch (_phaseIndex) {
      0 => MascotMood.breathingIn,
      1 => MascotMood.calm,
      _ => MascotMood.breathingOut,
    };
  }

  double get _mascotScale {
    if (_remainingSeconds == 0) return 1.04;
    return switch (_phaseIndex) {
      0 => 1.14,
      1 => 1.14,
      _ => 0.94,
    };
  }

  void _toggleOrRestart() {
    HapticsService.instance.lightImpact();
    setState(() {
      if (_remainingSeconds == 0) {
        _elapsedSeconds = 0;
        _isRunning = true;
        _startTimer();
      } else {
        _isRunning = !_isRunning;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primaryContainer, AppColors.surface],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.lg,
        AppSpacing.pageMargin,
        MediaQuery.of(context).padding.bottom + AppSpacing.pageMargin,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.tertiary.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Respirar 1 minuto', style: textTheme.headlineMedium),
              Semantics(
                identifier: 'btn_close_breathing',
                label: 'Cerrar ejercicio de respiración',
                button: true,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AnimatedScale(
            scale: _mascotScale,
            duration: const Duration(milliseconds: 1400),
            curve: Curves.easeInOut,
            child: MascotWidget(
              variant: MascotVariant.transition,
              mood: _mascotMood,
              size: 136,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            identifier: 'label_breathing_phase',
            label: _phaseTitle,
            child: Text(
              _phaseTitle,
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$mins:$secs',
            style: AppTheme.monoStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Ciclo 4 s inhala · 4 s sostén · 4 s exhala',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: _remainingSeconds == 0
                ? 'Repetir minuto'
                : (_isRunning ? 'Pausar' : 'Reanudar'),
            semanticsId: 'btn_toggle_breathing',
            onPressed: _toggleOrRestart,
          ),
        ],
      ),
    );
  }
}

class _LessonDetailSheet extends StatelessWidget {
  const _LessonDetailSheet({required this.lesson, this.formattedDate});

  final LessonModel lesson;
  final String? formattedDate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.78,
      ),
      decoration: const BoxDecoration(
        gradient: AppTheme.sheetGradient,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.lg,
        AppSpacing.pageMargin,
        MediaQuery.of(context).padding.bottom + AppSpacing.pageMargin,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.outlineVariant,
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 15,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formattedDate != null
                          ? 'Lección · $formattedDate'
                          : 'Lección del creador',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Semantics(
                identifier: 'btn_close_lesson',
                label: 'Cerrar lección',
                button: true,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(lesson.displayTitle, style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.md),
          Flexible(
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLowest,
                  borderRadius: BorderRadius.circular(AppRadii.lg),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Text(
                  lesson.content,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.onSurface,
                    height: 1.6,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Entendido',
            semanticsId: 'btn_lesson_done',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _InteractiveHomeMascot extends StatefulWidget {
  const _InteractiveHomeMascot({required this.mood});

  final MascotMood mood;

  @override
  State<_InteractiveHomeMascot> createState() => _InteractiveHomeMascotState();
}

class _InteractiveHomeMascotState extends State<_InteractiveHomeMascot>
    with SingleTickerProviderStateMixin {
  static const List<String> _companionPhrases = [
    'Qué bueno verte hoy.',
    'Aquí estoy contigo un rato.',
    'No tienes que resolver todo hoy.',
    'Un paso tranquilo también cuenta.',
    'Date un respiro si lo necesitas.',
    'Paso a paso, a tu propio ritmo.',
    'Hoy ya suma con solo estar aquí.',
    'Tómate este día con calma.',
  ];

  final math.Random _random = math.Random();
  late final AnimationController _bounceController;
  late final Animation<double> _bounceScale;
  Timer? _hideTimer;
  String? _activePhrase;
  int _lastIndex = -1;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _bounceScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.15).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 42,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.15, end: 0.95).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.95, end: 1.0).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 28,
      ),
    ]).animate(_bounceController);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _bounceController.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticsService.instance.lightImpact();

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!reduceMotion) {
      _bounceController.forward(from: 0);
    }

    var nextIndex = _random.nextInt(_companionPhrases.length);
    if (nextIndex == _lastIndex && _companionPhrases.length > 1) {
      nextIndex = (nextIndex + 1) % _companionPhrases.length;
    }
    _lastIndex = nextIndex;

    _hideTimer?.cancel();
    setState(() {
      _activePhrase = _companionPhrases[nextIndex];
    });

    _hideTimer = Timer(const Duration(milliseconds: 3600), () {
      if (!mounted) return;
      setState(() => _activePhrase = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Semantics(
          identifier: 'btn_home_mascot',
          label: 'Mascota de Volver a Mí, toca para ver un mensaje breve',
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleTap,
            child: ScaleTransition(
              scale: _bounceScale,
              child: MascotWidget(
                variant: MascotVariant.homeCorner,
                mood: widget.mood,
                size: 72,
                animate: false,
              ),
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
              alignment: Alignment.topRight,
              child: child,
            ),
          ),
          child: _activePhrase == null
              ? const SizedBox.shrink()
              : Padding(
                  key: ValueKey<String>(_activePhrase!),
                  padding: const EdgeInsets.only(top: 6),
                  child: Semantics(
                    identifier: 'bubble_mascot_message',
                    label: _activePhrase!,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 215),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLowest,
                          borderRadius: BorderRadius.circular(AppRadii.regular),
                          border: Border.all(
                            color: AppColors.accentLime,
                            width: 1.2,
                          ),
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
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.accentLime,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                _activePhrase!,
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.onSurface,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _DailyMediaThumbFallback extends StatelessWidget {
  const _DailyMediaThumbFallback({required this.platform});

  final String platform;

  @override
  Widget build(BuildContext context) {
    final colors = switch (platform) {
      'TikTok' => const [AppColors.charcoal, Color(0xFF3E2656)],
      'Instagram' => const [Color(0xFF833AB4), Color(0xFFF69D73)],
      _ => const [AppColors.primary, AppColors.tertiary],
    };

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
    );
  }
}
