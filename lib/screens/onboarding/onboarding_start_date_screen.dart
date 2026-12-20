import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_gradient_background.dart';

class OnboardingStartDateScreen extends StatefulWidget {
  const OnboardingStartDateScreen({super.key, this.isEditingFromProfile = false});

  final bool isEditingFromProfile;

  @override
  State<OnboardingStartDateScreen> createState() =>
      _OnboardingStartDateScreenState();
}

class _OnboardingStartDateScreenState extends State<OnboardingStartDateScreen> {
  static const _monthsEs = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  static const _weekdaysEs = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  late DateTime _today;
  late DateTime _selectedDate;
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    final existing = context.read<AuthProvider>().user?.journeyStartDate;
    if (existing != null) {
      final normalized = DateTime(existing.year, existing.month, existing.day);
      _selectedDate = normalized.isBefore(_today) ? _today : normalized;
    } else {
      _selectedDate = _today;
    }
    _displayedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
  }

  String _monthTitle(DateTime month) {
    final name = _monthsEs[month.month - 1];
    final capitalized = name[0].toUpperCase() + name.substring(1);
    return '$capitalized ${month.year}';
  }

  String _formattedSelectedDate(DateTime date) {
    return '${date.day} de ${_monthsEs[date.month - 1]}';
  }

  int get _daysUntilSelected {
    final diff = _selectedDate.difference(_today).inDays;
    return diff > 0 ? diff : 0;
  }

  bool get _canGoPreviousMonth {
    final prevMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month - 1,
      1,
    );
    return !prevMonth.isBefore(DateTime(_today.year, _today.month, 1));
  }

  void _previousMonth() {
    if (!_canGoPreviousMonth) return;
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month - 1,
        1,
      );
    });
  }

  void _nextMonth() {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + 1,
        1,
      );
    });
  }

  Future<void> _confirmStartDate() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateJourneyStartDate(
      _selectedDate,
      completeOnboardingFlow: !widget.isEditingFromProfile,
    );

    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              auth.errorMessage ?? 'No pudimos guardar tu fecha de inicio.',
            ),
            backgroundColor: AppColors.error,
          ),
        );
      return;
    }

    if (widget.isEditingFromProfile) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tu Día 1 se actualizó correctamente.')),
      );
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    final daysInMonth = DateUtils.getDaysInMonth(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    // DateTime.weekday: Monday = 1 .. Sunday = 7
    final leadingBlanks = _displayedMonth.weekday - 1;
    final totalCells = leadingBlanks + daysInMonth;
    final daysUntil = _daysUntilSelected;

    final summaryTitle = daysUntil > 0
        ? 'Tu camino comienza en $daysUntil ${daysUntil == 1 ? 'día' : 'días'}'
        : 'Tu camino comienza el ${_formattedSelectedDate(_selectedDate)}';
    final summarySubtitle = daysUntil > 0
        ? 'Fecha elegida: ${_formattedSelectedDate(_selectedDate)}'
        : 'Fecha seleccionada · Hoy';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.darkStatusBar,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.pageMargin),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top header
                Row(
                  children: [
                    Semantics(
                      identifier: 'btn_back_start_date',
                      label: 'Volver atrás',
                      button: true,
                      child: IconButton.outlined(
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else if (!widget.isEditingFromProfile) {
                            context.go('/onboarding/transition');
                          }
                        },
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.surfaceLowest,
                          side: const BorderSide(
                            color: AppColors.outlineVariant,
                          ),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    ),
                    if (!widget.isEditingFromProfile) ...[
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          child: const LinearProgressIndicator(
                            value: 1.0,
                            minHeight: 8,
                            backgroundColor: AppColors.primaryContainer,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text('3/3', style: AppTheme.monoStyle()),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Mi Día 1', style: textTheme.headlineLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Elige desde hoy hacia adelante cuándo decides empezar tu cambio.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // Calendar Card
                        AppCard(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Semantics(
                                    identifier: 'btn_calendar_prev',
                                    label: 'Mes anterior',
                                    button: true,
                                    child: IconButton(
                                      onPressed: _canGoPreviousMonth
                                          ? _previousMonth
                                          : null,
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppColors.surfaceLow,
                                        foregroundColor: AppColors.onSurface,
                                      ),
                                      icon: const Icon(
                                        Icons.chevron_left_rounded,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _monthTitle(_displayedMonth),
                                    style: textTheme.titleMedium,
                                  ),
                                  Semantics(
                                    identifier: 'btn_calendar_next',
                                    label: 'Mes siguiente',
                                    button: true,
                                    child: IconButton(
                                      onPressed: _nextMonth,
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppColors.surfaceLow,
                                        foregroundColor: AppColors.onSurface,
                                      ),
                                      icon: const Icon(
                                        Icons.chevron_right_rounded,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: _weekdaysEs
                                    .map(
                                      (d) => Expanded(
                                        child: Center(
                                          child: Text(
                                            d,
                                            style: textTheme.labelSmall
                                                ?.copyWith(
                                                  color: AppColors
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: totalCells,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 7,
                                      mainAxisSpacing: 6,
                                      crossAxisSpacing: 4,
                                    ),
                                itemBuilder: (context, index) {
                                  if (index < leadingBlanks) {
                                    return const SizedBox.shrink();
                                  }
                                  final day = index - leadingBlanks + 1;
                                  final date = DateTime(
                                    _displayedMonth.year,
                                    _displayedMonth.month,
                                    day,
                                  );
                                  final isPast = date.isBefore(_today);
                                  final isToday = DateUtils.isSameDay(
                                    date,
                                    _today,
                                  );
                                  final isSelected = DateUtils.isSameDay(
                                    date,
                                    _selectedDate,
                                  );

                                  return Semantics(
                                    identifier: 'calendar_day_$day',
                                    label: 'Día $day',
                                    selected: isSelected,
                                    enabled: !isPast,
                                    button: !isPast,
                                    child: InkWell(
                                      onTap: isPast
                                          ? null
                                          : () => setState(
                                              () => _selectedDate = date,
                                            ),
                                      customBorder: const CircleBorder(),
                                      child: Center(
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 150,
                                          ),
                                          width: 38,
                                          height: 38,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.primary
                                                : isToday
                                                ? AppColors.primaryContainer
                                                : Colors.transparent,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '$day',
                                            style:
                                                (isSelected || isToday
                                                        ? textTheme.labelMedium
                                                        : textTheme.bodyMedium)
                                                    ?.copyWith(
                                                      color: isSelected
                                                          ? AppColors.onPrimary
                                                          : isPast
                                                          ? AppColors.outline
                                                                .withValues(
                                                                  alpha: 0.4,
                                                                )
                                                          : isToday
                                                          ? AppColors
                                                                .onPrimaryContainer
                                                          : AppColors.onSurface,
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        // Highlighted Start Date Summary Card
                        Semantics(
                          identifier: 'card_selected_start_date',
                          label: summaryTitle,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            decoration: BoxDecoration(
                              color: daysUntil > 0
                                  ? AppColors.softPeach
                                  : AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(AppRadii.xl),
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
                                  child: Icon(
                                    daysUntil > 0
                                        ? Icons.schedule_rounded
                                        : Icons.event_available_rounded,
                                    color: daysUntil > 0
                                        ? AppColors.onSecondary
                                        : AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        summarySubtitle,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: daysUntil > 0
                                              ? AppColors.onSecondaryContainer
                                              : AppColors.onPrimaryContainer,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        summaryTitle,
                                        style: textTheme.titleMedium?.copyWith(
                                          color: daysUntil > 0
                                              ? AppColors.onSecondary
                                              : AppColors.onPrimaryContainer,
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
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: widget.isEditingFromProfile
                      ? 'Guardar fecha de inicio'
                      : 'Empezar mi proceso',
                  semanticsId: 'btn_start_journey',
                  isLoading: auth.isLoading,
                  onPressed: _confirmStartDate,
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
