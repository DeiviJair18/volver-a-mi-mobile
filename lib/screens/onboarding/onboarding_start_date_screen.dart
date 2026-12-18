import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';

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
      _selectedDate = normalized.isAfter(_today) ? _today : normalized;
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

  bool get _canGoNextMonth {
    final nextMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month + 1,
      1,
    );
    return !nextMonth.isAfter(DateTime(_today.year, _today.month, 1));
  }

  void _previousMonth() {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month - 1,
        1,
      );
    });
  }

  void _nextMonth() {
    if (!_canGoNextMonth) return;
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

    return Scaffold(
      backgroundColor: AppColors.surface,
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
                        side: const BorderSide(color: AppColors.outlineVariant),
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
                'Elige o confirma la fecha en la que decides empezar tu cambio.',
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Semantics(
                                  identifier: 'btn_calendar_prev',
                                  label: 'Mes anterior',
                                  button: true,
                                  child: IconButton(
                                    onPressed: _previousMonth,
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
                                    onPressed: _canGoNextMonth
                                        ? _nextMonth
                                        : null,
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
                                          style: textTheme.labelSmall?.copyWith(
                                            color: AppColors.onSurfaceVariant,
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
                                final isFuture = date.isAfter(_today);
                                final isSelected = DateUtils.isSameDay(
                                  date,
                                  _selectedDate,
                                );

                                return Semantics(
                                  identifier: 'calendar_day_$day',
                                  label: 'Día $day',
                                  selected: isSelected,
                                  button: !isFuture,
                                  child: InkWell(
                                    onTap: isFuture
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
                                              : Colors.transparent,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          '$day',
                                          style:
                                              (isSelected
                                                      ? textTheme.labelMedium
                                                      : textTheme.bodyMedium)
                                                  ?.copyWith(
                                                    color: isSelected
                                                        ? AppColors.onPrimary
                                                        : isFuture
                                                        ? AppColors.outline
                                                              .withValues(
                                                                alpha: 0.45,
                                                              )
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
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
                              child: const Icon(
                                Icons.event_available_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Fecha seleccionada',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Tu camino comienza el ${_formattedSelectedDate(_selectedDate)}',
                                    style: textTheme.titleMedium?.copyWith(
                                      color: AppColors.onPrimaryContainer,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
    );
  }
}
