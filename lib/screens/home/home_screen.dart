import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/home_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/mascot_widget.dart';
import '../../widgets/mood_pill.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.autoLoad = true});

  final bool autoLoad;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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

  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final home = context.read<HomeProvider>();
        if (home.dailyMessage == null && !home.isLoading) {
          home.loadDashboard();
        }
      });
    }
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

  Future<void> _refresh() async {
    await Future.wait([
      context.read<AuthProvider>().refreshMe(),
      context.read<HomeProvider>().loadDashboard(),
    ]);
  }

  void _openMoodSheet() {
    final home = context.read<HomeProvider>();
    String selectedMood = home.currentMood;
    final noteController = TextEditingController(
      text: home.latestCheckin?.note ?? '',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isSaving = context.watch<HomeProvider>().isSavingCheckin;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.xl,
                AppSpacing.pageMargin,
                MediaQuery.of(context).viewInsets.bottom +
                    AppSpacing.pageMargin,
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
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    '¿Cómo te sientes hoy?',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Registrar tu estado emocional te ayuda a observar tu progreso con compasión.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppConstants.moodOptions.map((option) {
                      final selected = selectedMood == option.value;
                      return Semantics(
                        identifier: 'chip_mood_${option.value}',
                        label: option.label,
                        selected: selected,
                        button: true,
                        child: ChoiceChip(
                          label: Text('${option.emoji} ${option.label}'),
                          selected: selected,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surface,
                          labelStyle: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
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
                          onSelected: (_) =>
                              setModalState(() => selectedMood = option.value),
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
                      controller: noteController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Añade una nota breve si lo deseas...',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: 'Guardar estado de ánimo',
                    semanticsId: 'btn_save_checkin',
                    isLoading: isSaving,
                    onPressed: () async {
                      final ok = await context.read<HomeProvider>().saveCheckin(
                        mood: selectedMood,
                        note: noteController.text,
                      );
                      if (!sheetContext.mounted) return;
                      Navigator.of(sheetContext).pop();
                      if (ok && mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Estado de ánimo guardado para hoy.'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(noteController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final home = context.watch<HomeProvider>();
    final user = auth.user;
    final textTheme = Theme.of(context).textTheme;

    final dayNumber = (user?.daysSinceStart ?? home.dailyMessage?.dayNumber ?? 1)
        .clamp(1, 9999);
    final progressRatio = (dayNumber / 30).clamp(0.05, 1.0);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refresh,
          child: SingleChildScrollView(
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
                  label: 'Día $dayNumber de tu cambio',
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
                      children: [
                        const Positioned(
                          top: 10,
                          right: 10,
                          child: MascotWidget(
                            variant: MascotVariant.homeCorner,
                            size: 72,
                            animate: false,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.pageMargin),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 68),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                                          const Icon(
                                            Icons.auto_awesome_rounded,
                                            size: 16,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            'Tu proceso',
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
                                      'Día $dayNumber de tu cambio',
                                      style: textTheme.displaySmall?.copyWith(
                                        color: AppColors.onPrimary,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Cada día que te eliges suma fuerza y claridad.',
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
                                    'Meta 30 días',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.onPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.xl),

                // Coral Daily Message Card
                Semantics(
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
                                'Para ti',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.onSecondary,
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
                        else
                          Text(
                            '“${home.dailyMessage?.message ?? 'Hoy no tienes que tener todo resuelto; darte permiso de respirar ya es avanzar.'}”',
                            style: textTheme.titleMedium?.copyWith(
                              color: AppColors.onSecondary,
                              height: 1.45,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Guardado para tu día ${home.dailyMessage?.dayNumber ?? dayNumber}',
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
                                    : () => home.toggleFavorite(),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
